import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/config/auction_modes.dart';
import '../core/theme/app_colors.dart';
import '../models/user_profile.dart';
import '../models/room.dart';
import '../services/supabase_service.dart';
import '../widgets/app_header.dart';
import '../widgets/app_footer.dart';
import 'create_room_screen.dart';
import 'join_room_screen.dart';
import 'lobby_screen.dart';
import 'auction_screen.dart';
import 'unsold_selection_screen.dart';
import 'analysis_screen.dart';
import 'landing_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  UserProfile? _profile;
  List<Room> _myRooms = [];
  List<Map<String, dynamic>> _feedbacks = [];
  final TextEditingController _feedbackController = TextEditingController();
  bool _submittingFeedback = false;

  int _playedCount = 0;
  int _finishedCount = 0;
  int _activeCount = 0;
  int _playersBought = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  @override
  void dispose() {
    _feedbackController.dispose();
    super.dispose();
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good Morning';
    if (h < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  Future<void> _loadDashboardData() async {
    final user = SupabaseService().currentUser;
    if (user == null) {
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const LandingScreen()),
        );
      }
      return;
    }

    final profile = await SupabaseService().getProfile(user.id);
    final rooms = await SupabaseService().getUserRooms();

    int bought = 0;
    try {
      final teamRows = await SupabaseService().client
          .from('room_teams')
          .select('squad_count')
          .eq('user_id', user.id);
      for (final row in (teamRows as List)) {
        bought += (row['squad_count'] as num?)?.toInt() ?? 0;
      }
    } catch (_) {}

    List<Map<String, dynamic>> fbs = [];
    try {
      final fbRes = await SupabaseService().client
          .from('feedbacks')
          .select('*')
          .order('created_at', ascending: false)
          .limit(5);
      fbs = (fbRes as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (_) {}

    final finished = rooms.where((r) => r.status == 'finished').length;
    final active = rooms
        .where((r) => r.status == 'active' || r.status == 'unsold_round')
        .length;

    if (mounted) {
      setState(() {
        _profile = profile;
        _myRooms = rooms;
        _feedbacks = fbs;
        _playedCount = rooms.length;
        _finishedCount = finished;
        _activeCount = active;
        _playersBought = bought;
        _isLoading = false;
      });
    }
  }

  Future<void> _submitFeedback() async {
    final text = _feedbackController.text.trim();
    if (text.isEmpty || _submittingFeedback) return;
    setState(() => _submittingFeedback = true);

    final userName = _profile?.displayName ?? 'Anonymous';
    try {
      await SupabaseService().client
          .from('feedbacks')
          .insert({'user_name': userName, 'text': text});
      _feedbackController.clear();
      if (mounted) {
        setState(() {
          _feedbacks = [
            {'user_name': userName, 'text': text},
            ..._feedbacks,
          ].take(5).toList();
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Thanks for your feedback!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not send feedback: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _submittingFeedback = false);
    }
  }

  void _handleNavigateToRoom(Room room) {
    Widget destination;
    if (room.status == 'waiting') {
      destination = LobbyScreen(roomCode: room.code);
    } else if (room.status == 'active' ||
        room.status == 'paused' ||
        room.status == 'unsold_round') {
      destination = AuctionScreen(roomCode: room.code);
    } else if (room.status == 'unsold_selection') {
      destination = UnsoldSelectionScreen(roomCode: room.code);
    } else {
      destination = AnalysisScreen(roomCode: room.code);
    }
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => destination))
        .then((_) => _loadDashboardData());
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

  Future<void> _signOut() async {
    await SupabaseService().signOut();
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LandingScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppHeader(
        showBack: false,
        profile: _profile,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, size: 18, color: AppColors.textMuted),
            tooltip: 'Sign Out',
            onPressed: _signOut,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.gold))
          : RefreshIndicator(
              color: AppColors.gold,
              backgroundColor: AppColors.surfaceCard,
              onRefresh: _loadDashboardData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Greeting Banner matching DashboardPage.jsx
                    Text(
                      '${_greeting()}, ${_profile?.displayName ?? "Manager"}',
                      style: GoogleFonts.dmSans(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_profile?.avatarUrl ?? "🦁"} ${_profile?.teamName ?? "Team Alpha"} · Ready for the next auction?',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.gold,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 18),

                    // 4 Real Quick Stats Tiles (matching DashboardPage.jsx)
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 2.35,
                      children: [
                        _buildStatTile('$_playedCount', 'Auctions Played', AppColors.gold),
                        _buildStatTile('$_finishedCount', 'Finished Rooms', AppColors.greenLight),
                        _buildStatTile('$_activeCount', 'Active Rooms', AppColors.ember),
                        _buildStatTile('$_playersBought', 'Players Bought', AppColors.blueLight),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // Primary Actions: CREATE & JOIN
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () {
                              Navigator.of(context)
                                  .push(MaterialPageRoute(
                                      builder: (_) => const CreateRoomScreen()))
                                  .then((_) => _loadDashboardData());
                            },
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xFF281708), Color(0xFF140E1A)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                    color: AppColors.ember.withOpacity(0.45)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('🔨', style: TextStyle(fontSize: 26)),
                                  const SizedBox(height: 10),
                                  Text(
                                    'CREATE ROOM',
                                    style: GoogleFonts.bebasNeue(
                                      fontSize: 21,
                                      letterSpacing: 1.4,
                                      color: AppColors.gold,
                                    ),
                                  ),
                                  const Text(
                                    'Host a live auction room',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: InkWell(
                            onTap: () {
                              Navigator.of(context)
                                  .push(MaterialPageRoute(
                                      builder: (_) => const JoinRoomScreen()))
                                  .then((_) => _loadDashboardData());
                            },
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceCard,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('🎟️', style: TextStyle(fontSize: 26)),
                                  const SizedBox(height: 10),
                                  Text(
                                    'JOIN ROOM',
                                    style: GoogleFonts.bebasNeue(
                                      fontSize: 21,
                                      letterSpacing: 1.4,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const Text(
                                    'Enter a 6-char room code',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Sports Arenas matching DashboardPage.jsx
                    Text(
                      'SPORTS ARENAS',
                      style: GoogleFonts.jetBrainsMono(
                        color: AppColors.textMuted,
                        fontSize: 10,
                        letterSpacing: 2.0,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),

                    _buildArenaRow(
                      icon: '🏏',
                      name: 'IPL Cricket',
                      meta: '235 Players · ₹120Cr · 8 Overseas',
                      badge: 'LIVE',
                      color: AppColors.gold,
                      onTap: () {
                        Navigator.of(context)
                            .push(MaterialPageRoute(
                              builder: (_) =>
                                  const CreateRoomScreen(initialSport: 'ipl'),
                            ))
                            .then((_) => _loadDashboardData());
                      },
                    ),
                    const SizedBox(height: 8),
                    _buildArenaRow(
                      icon: '🏆',
                      name: 'IPL LEGENDS',
                      meta: '150 Players · ₹120Cr · 8 Max Teams',
                      badge: 'LIVE',
                      color: AppColors.legendsGold,
                      onTap: () {
                        Navigator.of(context)
                            .push(MaterialPageRoute(
                              builder: (_) => const CreateRoomScreen(
                                  initialSport: 'ipl_legends'),
                            ))
                            .then((_) => _loadDashboardData());
                      },
                    ),
                    const SizedBox(height: 8),
                    _buildArenaRow(
                      icon: '⚽',
                      name: 'World Football',
                      meta: '500+ Players · ₹200M · 10 Positions',
                      badge: 'COMING SOON',
                      color: AppColors.green,
                    ),
                    const SizedBox(height: 26),

                    // Recent Rooms
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'RECENT ROOMS (${_myRooms.length})',
                          style: GoogleFonts.jetBrainsMono(
                            color: AppColors.textMuted,
                            fontSize: 10,
                            letterSpacing: 2.0,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.refresh,
                              size: 16, color: AppColors.textMuted),
                          onPressed: _loadDashboardData,
                          constraints: const BoxConstraints(),
                          padding: EdgeInsets.zero,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    if (_myRooms.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceCard,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: const Column(
                          children: [
                            Text('🏟️', style: TextStyle(fontSize: 30)),
                            SizedBox(height: 8),
                            Text('No rooms yet',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white)),
                            SizedBox(height: 4),
                            Text(
                              'Create a room or join with a friend’s code to start bidding.',
                              style: TextStyle(
                                  fontSize: 12, color: AppColors.textMuted),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _myRooms.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, index) {
                          final room = _myRooms[index];
                          final statusColor = room.status == 'waiting'
                              ? AppColors.gold
                              : (room.status == 'finished'
                                  ? AppColors.textMuted
                                  : AppColors.greenLight);
                          final statusLabel = room.status == 'waiting'
                              ? 'WAITING'
                              : (room.status == 'finished'
                                  ? 'FINISHED'
                                  : 'LIVE');

                          return InkWell(
                            onTap: () => _handleNavigateToRoom(room),
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceCard,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Row(
                                children: [
                                  Text(room.modeConfig.icon,
                                      style: const TextStyle(fontSize: 22)),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          room.roomName?.isNotEmpty == true
                                              ? room.roomName!
                                              : room.code,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                            color: Colors.white,
                                          ),
                                        ),
                                        Text(
                                          '${room.code} · ${room.modeConfig.shortLabel} · ${room.teams.length}/${room.maxTeams} teams',
                                          style: GoogleFonts.jetBrainsMono(
                                            fontSize: 10,
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: statusColor.withOpacity(0.12),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                          color: statusColor.withOpacity(0.4)),
                                    ),
                                    child: Text(
                                      statusLabel,
                                      style: GoogleFonts.jetBrainsMono(
                                        color: statusColor,
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    const SizedBox(height: 26),

                    // Community Feedback section matching DashboardPage.jsx
                    Text(
                      'COMMUNITY FEEDBACK',
                      style: GoogleFonts.jetBrainsMono(
                        color: AppColors.textMuted,
                        fontSize: 10,
                        letterSpacing: 2.0,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceCard,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _feedbackController,
                                  decoration: const InputDecoration(
                                    hintText: 'Share a suggestion or feedback...',
                                    isDense: true,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton(
                                onPressed:
                                    _submittingFeedback ? null : _submitFeedback,
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 12),
                                ),
                                child: _submittingFeedback
                                    ? const SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: AppColors.background),
                                      )
                                    : const Text('Send'),
                              ),
                            ],
                          ),
                          if (_feedbacks.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            ..._feedbacks.take(3).map(
                                  (fb) => Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text('💬 ',
                                            style: TextStyle(fontSize: 12)),
                                        Expanded(
                                          child: RichText(
                                            text: TextSpan(
                                              style: const TextStyle(
                                                  fontSize: 11.5,
                                                  color:
                                                      AppColors.textSecondary),
                                              children: [
                                                TextSpan(
                                                  text:
                                                      '${fb['user_name'] ?? 'Manager'}: ',
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    color: AppColors.gold,
                                                  ),
                                                ),
                                                TextSpan(
                                                    text: fb['text']
                                                            ?.toString() ??
                                                        ''),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),

                    // Donate & Support matching DashboardPage.jsx
                    Center(
                      child: Column(
                        children: [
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
                                  const Text('❤️',
                                      style: TextStyle(fontSize: 16)),
                                  const SizedBox(width: 8),
                                  Text(
                                    'DONATE & SUPPORT',
                                    style: GoogleFonts.dmSans(
                                      color: AppColors.gold,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1.6,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Donate to help us keep this project alive and bring new updates ❤️',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    const AppFooter(),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildStatTile(String value, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: GoogleFonts.jetBrainsMono(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _buildArenaRow({
    required String icon,
    required String name,
    required String meta,
    required String badge,
    required Color color,
    VoidCallback? onTap,
  }) {
    final enabled = onTap != null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: enabled ? color.withOpacity(0.32) : AppColors.border,
          ),
        ),
        child: Row(
          children: [
            Text(icon, style: const TextStyle(fontSize: 24)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    meta,
                    style: const TextStyle(
                        fontSize: 11, color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: enabled
                    ? color.withOpacity(0.14)
                    : Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: enabled ? color.withOpacity(0.45) : AppColors.border,
                ),
              ),
              child: Text(
                badge,
                style: GoogleFonts.jetBrainsMono(
                  fontSize: 8.5,
                  fontWeight: FontWeight.bold,
                  color: enabled ? color : AppColors.textMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
