import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/squad_exporter.dart';
import '../models/room.dart';
import '../services/supabase_service.dart';
import '../widgets/app_header.dart';

class ExportScreen extends StatefulWidget {
  final String roomCode;

  const ExportScreen({super.key, required this.roomCode});

  @override
  State<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends State<ExportScreen> {
  Room? _room;
  bool _isLoading = true;
  bool _isExporting = false;

  @override
  void initState() {
    super.initState();
    _loadRoom();
  }

  Future<void> _loadRoom() async {
    final room = await SupabaseService().getRoomByCode(widget.roomCode);
    if (mounted) {
      setState(() {
        _room = room;
        _isLoading = false;
      });
    }
  }

  Future<void> _exportAll() async {
    if (_room == null || _room!.teams.isEmpty) return;
    setState(() => _isExporting = true);

    try {
      await SquadExporter.exportAllSquads(_room!.teams, widget.roomCode);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _exportMyTeam() async {
    final user = SupabaseService().currentUser;
    if (_room == null || user == null) return;

    final myTeam = _room!.teams.where((t) => t.userId == user.id).firstOrNull;
    if (myTeam == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your team was not found in this room')),
      );
      return;
    }

    setState(() => _isExporting = true);
    try {
      await SquadExporter.exportMyTeam(myTeam, widget.roomCode);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppHeader(
        title: 'EXPORT SQUADS',
        subtitle: 'ROOM ${widget.roomCode}',
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.gold))
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF261D0C), Color(0xFF141424)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.gold.withOpacity(0.4)),
                    ),
                    child: Column(
                      children: [
                        const Text('📊', style: TextStyle(fontSize: 40)),
                        const SizedBox(height: 12),
                        Text(
                          'EXPORT AUCTION ROSTER',
                          style: GoogleFonts.bebasNeue(
                            fontSize: 26,
                            letterSpacing: 2.0,
                            color: AppColors.gold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Generate spreadsheet-compatible CSV files containing complete squad compositions, base vs sold prices, and player performance stats.',
                          style: TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Export All Squads Card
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
                        const Row(
                          children: [
                            Text('📑', style: TextStyle(fontSize: 22)),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Full Tournament Spreadsheet',
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Includes all ${_room?.teams.length ?? 0} participating franchises, budget spends, and player stats in a single shared file.',
                          style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton.icon(
                            onPressed: _isExporting ? null : _exportAll,
                            icon: const Icon(Icons.share, size: 18),
                            label: const Text('EXPORT ALL SQUADS'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Export My Team Card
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
                        const Row(
                          children: [
                            Text('🛡️', style: TextStyle(fontSize: 22)),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'My Team Squad Roster',
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Export your personal franchise picks with detailed playing styles and acquisition values.',
                          style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: OutlinedButton.icon(
                            onPressed: _isExporting ? null : _exportMyTeam,
                            icon: const Icon(Icons.file_download_outlined, size: 18),
                            label: const Text('EXPORT MY TEAM ONLY'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.gold,
                              side: const BorderSide(color: AppColors.gold),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
