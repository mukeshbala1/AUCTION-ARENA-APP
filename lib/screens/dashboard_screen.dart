import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme/app_colors.dart';
import '../models/user_profile.dart';
import '../models/room.dart';
import '../services/supabase_service.dart';
import '../widgets/app_header.dart';
import 'create_room_screen.dart';
import 'join_room_screen.dart';
import 'lobby_screen.dart';
import 'auction_screen.dart';
import 'analysis_screen.dart';
import 'landing_screen.dart';
import 'info_screens.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  UserProfile? _profile;
  List<Room> _myRooms = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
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

    if (mounted) {
      setState(() {
        _profile = profile;
        _myRooms = rooms;
        _isLoading = false;
      });
    }
  }

  void _handleNavigateToRoom(Room room) {
    if (room.status == 'waiting') {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => LobbyScreen(roomCode: room.code)),
      ).then((_) => _loadDashboardData());
    } else if (room.status == 'active' || room.status == 'paused') {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => AuctionScreen(roomCode: room.code)),
      ).then((_) => _loadDashboardData());
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => AnalysisScreen(roomCode: room.code)),
      ).then((_) => _loadDashboardData());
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
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.gold),
            )
          : RefreshIndicator(
              color: AppColors.gold,
              backgroundColor: AppColors.surface,
              onRefresh: _loadDashboardData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Welcome Banner
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'WELCOME, ${_profile?.displayName.toUpperCase() ?? "MANAGER"}',
                              style: GoogleFonts.bebasNeue(
                                fontSize: 28,
                                letterSpacing: 1.5,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              'Franchise: ${_profile?.teamName ?? "Alpha"}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.gold,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.green.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.green.withOpacity(0.3)),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CircleAvatar(radius: 3, backgroundColor: AppColors.green),
                              SizedBox(width: 6),
                              Text(
                                'ARENA ONLINE',
                                style: TextStyle(
                                  color: AppColors.greenLight,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.0,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),

                    // Two Primary Action Cards: CREATE & JOIN
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => const CreateRoomScreen()),
                              ).then((_) => _loadDashboardData());
                            },
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xFF261D10), Color(0xFF1B1610)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppColors.gold.withOpacity(0.4)),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.gold.withOpacity(0.15),
                                    blurRadius: 15,
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('🔨', style: TextStyle(fontSize: 28)),
                                  const SizedBox(height: 12),
                                  Text(
                                    'CREATE ROOM',
                                    style: GoogleFonts.bebasNeue(
                                      fontSize: 20,
                                      letterSpacing: 1.2,
                                      color: AppColors.gold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                    'Host a custom live auction with custom rules',
                                    style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: InkWell(
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => const JoinRoomScreen()),
                              ).then((_) => _loadDashboardData());
                            },
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('🎟️', style: TextStyle(fontSize: 28)),
                                  const SizedBox(height: 12),
                                  Text(
                                    'JOIN ROOM',
                                    style: GoogleFonts.bebasNeue(
                                      fontSize: 20,
                                      letterSpacing: 1.2,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                    'Enter 6-digit code to enter a live lobby',
                                    style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),

                    // Sport Quick Selector
                    Text(
                      'AVAILABLE SPORTS',
                      style: GoogleFonts.spaceMono(
                        color: AppColors.textMuted,
                        fontSize: 10,
                        letterSpacing: 2.0,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),

                    _buildSportRow(
                      icon: '🏏',
                      name: 'IPL Cricket 2025',
                      desc: 'Full retain & mega auction roster',
                      status: 'READY',
                      color: AppColors.gold,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const CreateRoomScreen(initialSport: 'ipl'),
                          ),
                        ).then((_) => _loadDashboardData());
                      },
                    ),
                    const SizedBox(height: 8),
                    _buildSportRow(
                      icon: '🤼',
                      name: 'Pro Kabaddi League',
                      desc: 'Category A/B/C raiders & defenders',
                      status: 'COMING SOON',
                      color: AppColors.coral,
                    ),
                    const SizedBox(height: 8),
                    _buildSportRow(
                      icon: '⚽',
                      name: 'European Football',
                      desc: 'Premier League, La Liga & Champions League',
                      status: 'COMING SOON',
                      color: AppColors.green,
                    ),
                    const SizedBox(height: 32),

                    // Your Rooms History
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'YOUR AUCTION ROOMS (${_myRooms.length})',
                          style: GoogleFonts.spaceMono(
                            color: AppColors.textMuted,
                            fontSize: 10,
                            letterSpacing: 2.0,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (_myRooms.isNotEmpty)
                          IconButton(
                            icon: const Icon(Icons.refresh, size: 16, color: AppColors.textMuted),
                            onPressed: _loadDashboardData,
                            constraints: const BoxConstraints(),
                            padding: EdgeInsets.zero,
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    if (_myRooms.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(28),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          children: [
                            const Text('🏟️', style: TextStyle(fontSize: 32)),
                            const SizedBox(height: 10),
                            const Text(
                              'No Active Rooms Found',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Create a new room or join with a room code to get started',
                              style: TextStyle(fontSize: 12, color: AppColors.textMuted),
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
                        itemBuilder: (context, index) {
                          final room = _myRooms[index];
                          final isActive = room.status == 'active';
                          final isWaiting = room.status == 'waiting';
                          final hasCustomName = room.roomName?.isNotEmpty == true &&
                              !room.roomName!.toLowerCase().contains(room.code.toLowerCase());

                          return InkWell(
                            onTap: () => _handleNavigateToRoom(room),
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: isActive
                                      ? AppColors.green.withOpacity(0.5)
                                      : isWaiting
                                          ? AppColors.gold.withOpacity(0.3)
                                          : AppColors.border,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Text(
                                    room.sport == 'kabaddi' ? '🤼' : room.sport == 'football' ? '⚽' : '🏏',
                                    style: const TextStyle(fontSize: 22),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                room.roomName?.isNotEmpty == true
                                                    ? room.roomName!
                                                    : 'Room ${room.code}',
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 14,
                                                  color: Colors.white,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            if (hasCustomName) ...[
                                              const SizedBox(width: 6),
                                              Text(
                                                '#${room.code}',
                                                style: GoogleFonts.spaceMono(
                                                  color: AppColors.gold,
                                                  fontSize: 10,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '${room.teams.length} Teams • ${room.purseLakhs ~/ 100} Cr Purse',
                                        style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  constraints: const BoxConstraints(maxWidth: 80),
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: isActive
                                        ? AppColors.green.withOpacity(0.15)
                                        : isWaiting
                                            ? AppColors.gold.withOpacity(0.15)
                                            : Colors.white.withOpacity(0.05),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    room.status == 'unsold_selection'
                                        ? 'UNSOLD'
                                        : room.status.replaceAll('_', ' ').toUpperCase(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 0.5,
                                      color: isActive
                                          ? AppColors.greenLight
                                          : isWaiting
                                              ? AppColors.gold
                                              : AppColors.textMuted,
                                    ),
                                  ),
                                ),
                                  const SizedBox(width: 8),
                                  const Icon(Icons.arrow_forward_ios, size: 12, color: AppColors.textMuted),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    const SizedBox(height: 32),

                    // Quick links
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        TextButton(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const HowItWorksScreen()),
                            );
                          },
                          child: const Text('How to Play', style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
                        ),
                        const Text('•', style: TextStyle(color: AppColors.textMuted)),
                        TextButton(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const RulesScreen()),
                            );
                          },
                          child: const Text('Rules & Budget', style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildSportRow({
    required String icon,
    required String name,
    required String desc,
    required String status,
    required Color color,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Text(icon, style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  Text(
                    desc,
                    style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                status,
                style: TextStyle(
                  color: color,
                  fontSize: 8,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
