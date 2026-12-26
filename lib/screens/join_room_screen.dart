import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme/app_colors.dart';
import '../services/supabase_service.dart';
import '../widgets/app_header.dart';
import 'lobby_screen.dart';

class JoinRoomScreen extends StatefulWidget {
  final String? prefillCode;

  const JoinRoomScreen({super.key, this.prefillCode});

  @override
  State<JoinRoomScreen> createState() => _JoinRoomScreenState();
}

class _JoinRoomScreenState extends State<JoinRoomScreen> {
  final _codeController = TextEditingController();
  final _teamNameController = TextEditingController();
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    if (widget.prefillCode != null) {
      _codeController.text = widget.prefillCode!.toUpperCase();
    }
    final user = SupabaseService().currentUser;
    if (user != null) {
      SupabaseService().getProfile(user.id).then((p) {
        if (p != null && mounted) {
          setState(() {
            _teamNameController.text = p.teamName;
          });
        }
      });
    }
  }

  @override
  void dispose() {
    _codeController.dispose();
    _teamNameController.dispose();
    super.dispose();
  }

  Future<void> _handleJoin() async {
    final code = _codeController.text.trim().toUpperCase();
    final teamName = _teamNameController.text.trim();

    if (code.length != 6) {
      setState(() => _errorMessage = 'Please enter a valid 6-character room code');
      return;
    }
    if (teamName.isEmpty) {
      setState(() => _errorMessage = 'Please enter your team franchise name');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await SupabaseService().joinRoom(code: code, teamName: teamName);
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => LobbyScreen(roomCode: code)),
        );
      }
    } catch (e) {
      setState(() => _errorMessage = e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppHeader(title: 'JOIN ROOM', subtitle: 'ENTER CODE'),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(
                  child: Text('🎟️', style: TextStyle(fontSize: 48)),
                ),
                const SizedBox(height: 16),
                Text(
                  'JOIN AUCTION ROOM',
                  style: GoogleFonts.bebasNeue(
                    fontSize: 34,
                    letterSpacing: 2.0,
                    color: AppColors.gold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                const Text(
                  'Enter the 6-character room code shared by the host to participate in the live auction.',
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 28),

                if (_errorMessage != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.red.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.red.withOpacity(0.4)),
                    ),
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(color: AppColors.red, fontSize: 12),
                      textAlign: TextAlign.center,
                    ),
                  ),

                // 6-digit Code input
                TextField(
                  controller: _codeController,
                  textCapitalization: TextCapitalization.characters,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.spaceMono(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 8.0,
                    color: AppColors.gold,
                  ),
                  maxLength: 6,
                  decoration: const InputDecoration(
                    labelText: '6-CHAR ROOM CODE',
                    hintText: 'e.g. 7X9K2P',
                    counterText: '',
                    prefixIcon: Icon(Icons.pin_outlined, size: 20),
                  ),
                ),
                const SizedBox(height: 16),

                // Team Franchise Name
                TextField(
                  controller: _teamNameController,
                  decoration: const InputDecoration(
                    labelText: 'Your Team Name in this Room',
                    hintText: 'e.g. Kolkata Knights',
                    prefixIcon: Icon(Icons.shield_outlined, size: 20),
                  ),
                ),
                const SizedBox(height: 24),

                SizedBox(
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _handleJoin,
                    child: _isLoading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(color: AppColors.background, strokeWidth: 2),
                          )
                        : const Text(
                            'ENTER ROOM LOBBY 🚀',
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 0.8),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
