import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/theme/app_colors.dart';
import '../services/supabase_service.dart';
import 'dashboard_screen.dart';
import 'profile_setup_screen.dart';
import 'join_room_screen.dart';

class AuthScreen extends StatefulWidget {
  final bool initialIsSignUp;
  final bool isGuestDirect;

  const AuthScreen({
    super.key,
    this.initialIsSignUp = false,
    this.isGuestDirect = false,
  });

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  late bool isSignUp;
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _teamController = TextEditingController();
  final _roomCodeController = TextEditingController();

  StreamSubscription<AuthState>? _authSubscription;
  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    isSignUp = widget.initialIsSignUp;
    if (widget.isGuestDirect) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _handleGuestLogin());
    }

    // Listen to Supabase Auth State (catches OAuth redirect from web or native)
    _authSubscription = SupabaseService().onAuthStateChange.listen((data) async {
      final session = data.session;
      if (session?.user != null && mounted) {
        try {
          final profile = await SupabaseService().getProfile(session!.user.id);
          if (!mounted) return;
          if (profile == null) {
            // First time user: go to Profile Setup (just like /setup on auctionarena.org)
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const ProfileSetupScreen()),
              (route) => false,
            );
          } else {
            // Existing user: go directly to Dashboard with all data preserved
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const DashboardScreen()),
              (route) => false,
            );
          }
        } catch (_) {}
      }
    });
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _teamController.dispose();
    _roomCodeController.dispose();
    super.dispose();
  }

  Future<void> _handleAuth() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      setState(() => _errorMessage = 'Please fill in both email and password');
      return;
    }
    if (password.length < 6) {
      setState(() => _errorMessage = 'Password must be at least 6 characters');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      if (isSignUp) {
        final res = await SupabaseService().signUpWithEmail(
          email,
          password,
          displayName: _nameController.text.trim().isNotEmpty
              ? _nameController.text.trim()
              : 'Manager',
          teamName: _teamController.text.trim().isNotEmpty
              ? _teamController.text.trim()
              : 'Challengers',
        );
        if (res.user != null && mounted) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const DashboardScreen()),
            (route) => false,
          );
        }
      } else {
        final res = await SupabaseService().signInWithEmail(email, password);
        if (res.user != null && mounted) {
          final profile = await SupabaseService().getProfile(res.user!.id);
          if (!mounted) return;
          if (profile == null) {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (_) => const ProfileSetupScreen()),
            );
          } else {
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const DashboardScreen()),
              (route) => false,
            );
          }
        }
      }
    } catch (e) {
      setState(() => _errorMessage = e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleGoogleSignIn() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // 100% Native Google Sign-In on Android
      final res = await SupabaseService().signInWithNativeGoogle();
      if (res.user != null && mounted) {
        final profile = await SupabaseService().getProfile(res.user!.id);
        if (!mounted) return;
        if (profile == null) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const ProfileSetupScreen()),
          );
        } else {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const DashboardScreen()),
            (route) => false,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        String msg = e.toString().replaceAll('Exception: ', '').replaceAll('PlatformException(', '').replaceAll(')', '');
        if (msg.contains('10') || msg.contains('ApiException')) {
          msg = 'Google Play Services configuration needed: Android Client ID with SHA-1 fingerprint. You can also sign in directly with Email or play as Guest below.';
        }
        setState(() => _errorMessage = msg);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleGuestLogin() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final res = await SupabaseService().signInAnonymously(
        name: 'Guest Manager',
        teamName: 'Dream XI',
      );
      if (res.user != null && mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const DashboardScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      setState(() => _errorMessage = 'Guest login notice: $e');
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
        title: Text(
          'AUCTION ARENA',
          style: GoogleFonts.bebasNeue(letterSpacing: 2.5, color: AppColors.gold, fontSize: 24),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Heading (Exact same as auctionarena.org)
                  Text(
                    'SIGN IN TO ARENA',
                    style: GoogleFonts.bebasNeue(
                      fontSize: 38,
                      letterSpacing: 2.5,
                      color: AppColors.textPrimary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Your profile, teams and history are waiting.',
                    style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),

                  // Error Banner
                  if (_errorMessage != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.red.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.red.withOpacity(0.4)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.info_outline, color: AppColors.red, size: 18),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: const TextStyle(color: AppColors.red, fontSize: 12, height: 1.3),
                            ),
                          ),
                        ],
                      ),
                    ),

                  // 1. Primary "Continue with Google" Button (Exact same as auctionarena.org)
                  ElevatedButton(
                    onPressed: _isLoading ? null : _handleGoogleSignIn,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white.withOpacity(0.08),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      side: BorderSide(color: Colors.white.withOpacity(0.2)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              // Google Logo
                              Container(
                                width: 22,
                                height: 22,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white,
                                ),
                                alignment: Alignment.center,
                                child: const Text(
                                  'G',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 14,
                                    color: Color(0xFF4285F4),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              const Text(
                                'Continue with Google',
                                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                              ),
                            ],
                          ),
                  ),
                  const SizedBox(height: 24),

                  // 2. Room Code Quick Join (Exact same as auctionarena.org)
                  Row(
                    children: [
                      const Expanded(child: Divider(color: AppColors.border)),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          'OR JOIN WITH A ROOM CODE',
                          style: GoogleFonts.spaceMono(
                            color: AppColors.textMuted,
                            fontSize: 10,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                      const Expanded(child: Divider(color: AppColors.border)),
                    ],
                  ),
                  const SizedBox(height: 16),

                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _roomCodeController,
                          textCapitalization: TextCapitalization.characters,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.spaceMono(
                            fontSize: 18,
                            letterSpacing: 4,
                            fontWeight: FontWeight.bold,
                            color: AppColors.gold,
                          ),
                          decoration: InputDecoration(
                            hintText: 'AX94KL',
                            hintStyle: TextStyle(color: AppColors.textMuted.withOpacity(0.4)),
                            filled: true,
                            fillColor: AppColors.surface,
                            contentPadding: const EdgeInsets.symmetric(vertical: 14),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: AppColors.border),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        height: 52,
                        child: ElevatedButton(
                          onPressed: () {
                            final code = _roomCodeController.text.trim().toUpperCase();
                            if (code.length >= 4) {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => JoinRoomScreen(prefillCode: code),
                                ),
                              );
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.gold,
                            foregroundColor: AppColors.background,
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text('Join →', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),

                  // 3. Email & Password Accordion (For users with email credentials)
                  Row(
                    children: [
                      const Expanded(child: Divider(color: AppColors.border)),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          'OR USE EMAIL / PASSWORD',
                          style: GoogleFonts.spaceMono(
                            color: AppColors.textMuted,
                            fontSize: 10,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                      const Expanded(child: Divider(color: AppColors.border)),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Toggle Sign In / Create Account
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              if (isSignUp) setState(() { isSignUp = false; _errorMessage = null; });
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: !isSignUp ? AppColors.gold : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                'SIGN IN',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.bebasNeue(
                                  letterSpacing: 1.5,
                                  fontSize: 15,
                                  color: !isSignUp ? AppColors.background : AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              if (!isSignUp) setState(() { isSignUp = true; _errorMessage = null; });
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: isSignUp ? AppColors.gold : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                'CREATE ACCOUNT',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.bebasNeue(
                                  letterSpacing: 1.5,
                                  fontSize: 15,
                                  color: isSignUp ? AppColors.background : AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  if (isSignUp) ...[
                    TextField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Display Name',
                        hintText: 'e.g. Rahul, Priya, Arjun...',
                        prefixIcon: Icon(Icons.person_outline, size: 20, color: AppColors.gold),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _teamController,
                      decoration: const InputDecoration(
                        labelText: 'Team Name',
                        hintText: 'e.g. Thunder Kings, Royal Strikers...',
                        prefixIcon: Icon(Icons.shield_outlined, size: 20, color: AppColors.gold),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],

                  TextField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email Address',
                      hintText: 'you@example.com',
                      prefixIcon: Icon(Icons.mail_outline, size: 20, color: AppColors.gold),
                    ),
                  ),
                  const SizedBox(height: 10),

                  TextField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      hintText: '••••••••',
                      prefixIcon: const Icon(Icons.lock_outline, size: 20, color: AppColors.gold),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword ? Icons.visibility_off : Icons.visibility,
                          size: 20,
                          color: AppColors.textMuted,
                        ),
                        onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _handleAuth,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.gold,
                        foregroundColor: AppColors.background,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.background),
                            )
                          : Text(
                              isSignUp ? 'REGISTER & ENTER ARENA' : 'SIGN IN WITH PASSWORD',
                              style: GoogleFonts.bebasNeue(fontSize: 16, letterSpacing: 1.5),
                            ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 4. Instant Guest Access
                  TextButton.icon(
                    onPressed: _isLoading ? null : _handleGuestLogin,
                    icon: const Icon(Icons.flash_on, size: 16, color: AppColors.gold),
                    label: const Text('Play Immediately as Guest'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Footer (Exact same as auctionarena.org)
                  const Text(
                    'First time? We\'ll set up your profile in 30 seconds.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11, color: AppColors.textMuted),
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
