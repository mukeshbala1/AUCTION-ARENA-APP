import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/config/auction_modes.dart';
import '../core/theme/app_colors.dart';
import '../services/supabase_service.dart';
import '../widgets/app_header.dart';
import '../widgets/app_footer.dart';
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
    final mode = AuctionModes.getMode(widget.initialSport);
    _selectedSport = mode.isEnabled ? mode.id : 'ipl';
    _applyModeDefaults(AuctionModes.getMode(_selectedSport));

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

  void _applyModeDefaults(AuctionModeConfig mode) {
    _purseCr = (mode.defaultPurseLakhs / 100).clamp(
      mode.minPurseLakhs / 100,
      mode.maxPurseLakhs / 100,
    );
    _squadLimit = mode.defaultSquadLimit.toDouble();
    _maxOverseas = mode.defaultMaxOverseas.toDouble();
  }

  void _selectSport(AuctionModeConfig mode) {
    if (!mode.isEnabled || _selectedSport == mode.id) return;
    setState(() {
      _selectedSport = mode.id;
      if (mode.isLegends) {
        if (!mode.allowedSquadLimits!.contains(_squadLimit.toInt())) {
          _squadLimit = mode.defaultSquadLimit.toDouble();
        }
        if (!mode.allowedMaxOverseas!.contains(_maxOverseas.toInt())) {
          _maxOverseas = mode.defaultMaxOverseas.toDouble();
        }
      } else {
        _squadLimit = _squadLimit.clamp(
          mode.minSquadLimit.toDouble(),
          mode.maxSquadLimit.toDouble(),
        );
        _maxOverseas = _maxOverseas.clamp(
          mode.minMaxOverseas.toDouble(),
          mode.maxMaxOverseas.toDouble(),
        );
      }
      _purseCr = _purseCr.clamp(
        mode.minPurseLakhs / 100,
        mode.maxPurseLakhs / 100,
      );
    });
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
        purseLakhs: (_purseCr * 100).round(),
        squadLimit: _squadLimit.round(),
        maxOverseas: _maxOverseas.round(),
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
          SnackBar(
            content: Text(
              'Failed to create room: ${e.toString().replaceAll('Exception: ', '')}',
            ),
            backgroundColor: Colors.redAccent.shade700,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mode = AuctionModes.getMode(_selectedSport);
    final isLegends = mode.isLegends;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppHeader(title: 'CREATE ROOM', subtitle: 'ROOM CONFIGURATION'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isLegends ? 'CREATE LEGENDS ROOM' : 'AUCTION ROOM SETTINGS',
              style: GoogleFonts.bebasNeue(
                fontSize: 32,
                letterSpacing: 2.0,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              isLegends
                  ? 'Greatest IPL Players · 150 all-time legends · Up to 8 teams.'
                  : 'Customize budget, squad limits, and player order for your room (up to ${mode.maxTeams} teams).',
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 24),

            // Mode Selection
            Text(
              'SELECT SPORT / MODE',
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
                  mode: AuctionModes.ipl,
                  label: 'IPL Cricket',
                  color: AppColors.gold,
                ),
                const SizedBox(width: 8),
                _buildSportOption(
                  mode: AuctionModes.iplLegends,
                  label: 'IPL Legends',
                  color: const Color(0xFFF5C451),
                ),
                const SizedBox(width: 8),
                _buildSportOption(
                  mode: AuctionModes.football,
                  label: 'Football',
                  color: AppColors.green,
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Room Name & Host Team Name
            TextField(
              controller: _roomNameController,
              decoration: InputDecoration(
                labelText: 'Room Title / Name (Optional)',
                hintText: isLegends
                    ? 'e.g. Legends Showdown'
                    : 'e.g. 2025 Mega Auction War',
                prefixIcon: const Icon(Icons.meeting_room_outlined, size: 20),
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.gold.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.gold.withOpacity(0.35)),
                        ),
                        child: Text(
                          'MAX ${mode.maxTeams} TEAMS',
                          style: GoogleFonts.spaceMono(
                            color: AppColors.gold,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Purse Slider (50–150 Cr matching backend validation)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Team Budget Purse',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      Text(
                        '₹${_purseCr.round()} Crore',
                        style: GoogleFonts.spaceMono(
                            color: AppColors.gold, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  Slider(
                    value: _purseCr,
                    min: mode.minPurseLakhs / 100,
                    max: mode.maxPurseLakhs / 100,
                    divisions: ((mode.maxPurseLakhs - mode.minPurseLakhs) ~/ 500),
                    activeColor: AppColors.gold,
                    inactiveColor: AppColors.border,
                    onChanged: (val) => setState(() => _purseCr = val),
                  ),
                  const SizedBox(height: 14),

                  // Squad Limit (discrete chips for Legends, slider for IPL)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Max Squad Size',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      Text(
                        '${_squadLimit.round()} Players',
                        style: GoogleFonts.spaceMono(
                            color: AppColors.gold, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (mode.allowedSquadLimits != null)
                    Row(
                      children: mode.allowedSquadLimits!
                          .map((n) => Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 3),
                                  child: _buildChoiceChip(
                                    label: '$n',
                                    selected: _squadLimit.round() == n,
                                    onTap: () =>
                                        setState(() => _squadLimit = n.toDouble()),
                                  ),
                                ),
                              ))
                          .toList(),
                    )
                  else
                    Slider(
                      value: _squadLimit,
                      min: mode.minSquadLimit.toDouble(),
                      max: mode.maxSquadLimit.toDouble(),
                      divisions: mode.maxSquadLimit - mode.minSquadLimit,
                      activeColor: AppColors.gold,
                      inactiveColor: AppColors.border,
                      onChanged: (val) => setState(() => _squadLimit = val),
                    ),
                  const SizedBox(height: 14),

                  // Overseas Cap (discrete chips for Legends, slider for IPL)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Max Overseas Quota',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      Text(
                        '${_maxOverseas.round()} Overseas',
                        style: GoogleFonts.spaceMono(
                            color: AppColors.gold, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (mode.allowedMaxOverseas != null)
                    Row(
                      children: mode.allowedMaxOverseas!
                          .map((n) => Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 4),
                                  child: _buildChoiceChip(
                                    label: '$n',
                                    selected: _maxOverseas.round() == n,
                                    onTap: () =>
                                        setState(() => _maxOverseas = n.toDouble()),
                                  ),
                                ),
                              ))
                          .toList(),
                    )
                  else
                    Slider(
                      value: _maxOverseas,
                      min: mode.minMaxOverseas.toDouble(),
                      max: mode.maxMaxOverseas.toDouble(),
                      divisions: mode.maxMaxOverseas - mode.minMaxOverseas,
                      activeColor: AppColors.gold,
                      inactiveColor: AppColors.border,
                      onChanged: (val) => setState(() => _maxOverseas = val),
                    ),
                  const SizedBox(height: 18),

                  // Player Order
                  const Text('Player Lot Ordering',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _buildChoiceChip(
                          label: '🔀 Shuffled',
                          selected: _playerOrder == 'shuffled',
                          onTap: () => setState(() => _playerOrder = 'shuffled'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildChoiceChip(
                          label: '📋 Serial / Role',
                          selected: _playerOrder == 'serial',
                          onTap: () => setState(() => _playerOrder = 'serial'),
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
                        child: CircularProgressIndicator(
                            color: AppColors.background, strokeWidth: 2),
                      )
                    : Text(
                        isLegends
                            ? 'CREATE LEGENDS ROOM 🏆'
                            : 'CREATE ROOM & ENTER LOBBY 🚀',
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8),
                      ),
              ),
            ),
            const AppFooter(),
          ],
        ),
      ),
    );
  }

  Widget _buildChoiceChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.gold.withOpacity(0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? AppColors.gold : AppColors.border,
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: selected ? AppColors.gold : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }

  Widget _buildSportOption({
    required AuctionModeConfig mode,
    required String label,
    required Color color,
  }) {
    final isSelected = _selectedSport == mode.id;

    return Expanded(
      child: InkWell(
        onTap: mode.isEnabled ? () => _selectSport(mode) : null,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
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
              Text(mode.icon, style: const TextStyle(fontSize: 22)),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: mode.isEnabled
                      ? (isSelected ? color : AppColors.textPrimary)
                      : AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                mode.isEnabled
                    ? '${mode.totalPlayers} · ${mode.maxTeams}T'
                    : 'Soon',
                style: const TextStyle(fontSize: 8.5, color: AppColors.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
