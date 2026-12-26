import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme/app_colors.dart';
import '../services/supabase_service.dart';
import '../widgets/app_header.dart';
import 'lobby_screen.dart';

class CreateRoomScreen extends StatefulWidget {
  final String initialSport;

  const CreateRoomScreen({
    super.key,
    this.initialSport = 'ipl',
  });

  @override
  State<CreateRoomScreen> createState() => _CreateRoomScreenState();
}

class _CreateRoomScreenState extends State<CreateRoomScreen> {
  late String _selectedSport;
  final _roomNameController = TextEditingController();
  final _teamNameController = TextEditingController();

  double _purseCr = 120;
  double _squadLimit = 25;
  double _maxOverseas = 8;
  String _playerOrder = 'shuffled';
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _selectedSport = widget.initialSport;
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
    _roomNameController.dispose();
    _teamNameController.dispose();
    super.dispose();
  }

  Future<void> _handleCreate() async {
    final teamName = _teamNameController.text.trim();
    if (teamName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your team franchise name')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final room = await SupabaseService().createRoom(
        sport: _selectedSport,
        roomName: _roomNameController.text.trim(),
        teamName: teamName,
        purseLakhs: (_purseCr * 100).toInt(),
        squadLimit: _squadLimit.toInt(),
        maxOverseas: _maxOverseas.toInt(),
        playerOrder: _playerOrder,
      );

      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => LobbyScreen(roomCode: room.code)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to create room: $e')),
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
      appBar: const AppHeader(title: 'CREATE ROOM', subtitle: 'ROOM CONFIGURATION'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'AUCTION ROOM SETTINGS',
              style: GoogleFonts.bebasNeue(
                fontSize: 32,
                letterSpacing: 2.0,
                color: AppColors.textPrimary,
              ),
            ),
            const Text(
              'Customize budget, squad limits, and player order for your room.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 24),

            // Sport Selection
            Text(
              'SELECT SPORT',
              style: GoogleFonts.spaceMono(
                color: AppColors.textMuted,
                fontSize: 10,
                letterSpacing: 2.0,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _buildSportOption(
                  id: 'ipl',
                  icon: '🏏',
                  label: 'IPL Cricket',
                  color: AppColors.gold,
                  enabled: true,
                ),
                const SizedBox(width: 8),
                _buildSportOption(
                  id: 'kabaddi',
                  icon: '🤼',
                  label: 'Pro Kabaddi',
                  color: AppColors.coral,
                  enabled: false,
                ),
                const SizedBox(width: 8),
                _buildSportOption(
                  id: 'football',
                  icon: '⚽',
                  label: 'Football',
                  color: AppColors.green,
                  enabled: false,
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Room Name & Host Team Name
            TextField(
              controller: _roomNameController,
              decoration: const InputDecoration(
                labelText: 'Room Title / Name (Optional)',
                hintText: 'e.g. 2025 Mega Auction War',
                prefixIcon: Icon(Icons.meeting_room_outlined, size: 20),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _teamNameController,
              decoration: const InputDecoration(
                labelText: 'Your Team / Franchise Name *',
                hintText: 'e.g. Royal Challengers',
                prefixIcon: Icon(Icons.shield_outlined, size: 20),
              ),
            ),
            const SizedBox(height: 28),

            // Settings Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'RULES & FINANCIALS',
                    style: GoogleFonts.spaceMono(
                      color: AppColors.gold,
                      fontSize: 11,
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Purse Slider
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Team Budget Purse', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      Text(
                        '₹${_purseCr.toInt()} Crore',
                        style: GoogleFonts.spaceMono(color: AppColors.gold, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  Slider(
                    value: _purseCr,
                    min: 50,
                    max: 200,
                    divisions: 15,
                    activeColor: AppColors.gold,
                    inactiveColor: AppColors.border,
                    onChanged: (val) => setState(() => _purseCr = val),
                  ),
                  const SizedBox(height: 14),

                  // Squad Limit Slider
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Max Squad Size', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      Text(
                        '${_squadLimit.toInt()} Players',
                        style: GoogleFonts.spaceMono(color: AppColors.gold, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  Slider(
                    value: _squadLimit,
                    min: 15,
                    max: 30,
                    divisions: 15,
                    activeColor: AppColors.gold,
                    inactiveColor: AppColors.border,
                    onChanged: (val) => setState(() => _squadLimit = val),
                  ),
                  const SizedBox(height: 14),

                  // Overseas Limit Slider
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Max Overseas Quota', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      Text(
                        '${_maxOverseas.toInt()} Overseas',
                        style: GoogleFonts.spaceMono(color: AppColors.gold, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  Slider(
                    value: _maxOverseas,
                    min: 4,
                    max: 10,
                    divisions: 6,
                    activeColor: AppColors.gold,
                    inactiveColor: AppColors.border,
                    onChanged: (val) => setState(() => _maxOverseas = val),
                  ),
                  const SizedBox(height: 18),

                  // Player Order
                  const Text('Player Lot Ordering', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () => setState(() => _playerOrder = 'shuffled'),
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: _playerOrder == 'shuffled'
                                  ? AppColors.gold.withOpacity(0.15)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: _playerOrder == 'shuffled'
                                    ? AppColors.gold
                                    : AppColors.border,
                              ),
                            ),
                            child: const Text(
                              '🔀 Shuffled',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: InkWell(
                          onTap: () => setState(() => _playerOrder = 'role'),
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: _playerOrder == 'role'
                                  ? AppColors.gold.withOpacity(0.15)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: _playerOrder == 'role'
                                    ? AppColors.gold
                                    : AppColors.border,
                              ),
                            ),
                            child: const Text(
                              '📋 By Role',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // Submit Button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _handleCreate,
                child: _isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(color: AppColors.background, strokeWidth: 2),
                      )
                    : const Text(
                        'CREATE ROOM & ENTER LOBBY 🚀',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, letterSpacing: 0.8),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSportOption({
    required String id,
    required String icon,
    required String label,
    required Color color,
    required bool enabled,
  }) {
    final isSelected = _selectedSport == id;

    return Expanded(
      child: InkWell(
        onTap: enabled ? () => setState(() => _selectedSport = id) : null,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? color.withOpacity(0.12) : AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? color : AppColors.border,
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
          child: Column(
            children: [
              Text(icon, style: const TextStyle(fontSize: 24)),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: enabled ? (isSelected ? color : AppColors.textPrimary) : AppColors.textMuted,
                ),
              ),
              if (!enabled)
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Text('Soon', style: TextStyle(fontSize: 8, color: AppColors.textMuted)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
