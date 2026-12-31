import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/squad_exporter.dart';
import '../core/utils/squad_pdf_exporter.dart';
import '../models/room.dart';
import '../services/supabase_service.dart';
import '../widgets/app_header.dart';
import '../widgets/app_footer.dart';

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
  String? _exportStatus;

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

  Future<void> _runExport(String statusLabel, Future<void> Function() action) async {
    setState(() {
      _isExporting = true;
      _exportStatus = statusLabel;
    });
    try {
      await action();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isExporting = false;
          _exportStatus = null;
        });
      }
    }
  }

  Future<void> _exportAllPdf() async {
    if (_room == null || _room!.teams.isEmpty) return;
    await _runExport(
      'Generating visual PDF with player photos...',
      () => SquadPdfExporter.exportAllTeamsPdf(_room!),
    );
  }

  Future<void> _exportMyTeamPdf() async {
    final user = SupabaseService().currentUser;
    if (_room == null || user == null) return;
    final myTeam = _room!.teams.where((t) => t.userId == user.id).firstOrNull;
    if (myTeam == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your team was not found in this room')),
      );
      return;
    }
    await _runExport(
      'Generating ${myTeam.teamName} PDF...',
      () => SquadPdfExporter.exportMyTeamPdf(myTeam, _room!),
    );
  }

  Future<void> _exportAllCsv() async {
    if (_room == null || _room!.teams.isEmpty) return;
    await _runExport(
      'Building tournament CSV...',
      () => SquadExporter.exportAllSquads(_room!.teams, widget.roomCode),
    );
  }

  Future<void> _exportMyTeamCsv() async {
    final user = SupabaseService().currentUser;
    if (_room == null || user == null) return;
    final myTeam = _room!.teams.where((t) => t.userId == user.id).firstOrNull;
    if (myTeam == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your team was not found in this room')),
      );
      return;
    }
    await _runExport(
      'Building ${myTeam.teamName} CSV...',
      () => SquadExporter.exportMyTeam(myTeam, widget.roomCode),
    );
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
                          'Export visual A4-landscape PDF squad cards with player photos or spreadsheet-compatible CSV rosters.',
                          style: TextStyle(
                              fontSize: 12, color: AppColors.textSecondary, height: 1.4),
                          textAlign: TextAlign.center,
                        ),
                        if (_exportStatus != null) ...[
                          const SizedBox(height: 14),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.gold,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  _exportStatus!,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.gold,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Visual PDF Export Section
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.gold.withOpacity(0.35)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Text('🖼️', style: TextStyle(fontSize: 22)),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Visual Squad Cards (PDF)',
                                style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'A4 landscape pages with player photos, role badges, overseas flags, and purse summaries for ${_room?.teams.length ?? 0} franchises.',
                          style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          height: 46,
                          child: ElevatedButton.icon(
                            onPressed: _isExporting ? null : _exportAllPdf,
                            icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                            label: const Text('ALL TEAMS VISUAL PDF'),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          height: 44,
                          child: OutlinedButton.icon(
                            onPressed: _isExporting ? null : _exportMyTeamPdf,
                            icon: const Icon(Icons.badge_outlined, size: 18),
                            label: const Text('MY TEAM VISUAL PDF'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.gold,
                              side: const BorderSide(color: AppColors.gold),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // CSV Spreadsheet Export Section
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
                                'Spreadsheet Export (CSV)',
                                style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Complete squad compositions, base vs sold prices, playing styles, and player stats in CSV format.',
                          style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          height: 46,
                          child: OutlinedButton.icon(
                            onPressed: _isExporting ? null : _exportAllCsv,
                            icon: const Icon(Icons.table_chart_outlined, size: 18),
                            label: const Text('ALL SQUADS CSV'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: AppColors.border),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          height: 44,
                          child: TextButton.icon(
                            onPressed: _isExporting ? null : _exportMyTeamCsv,
                            icon: const Icon(Icons.file_download_outlined, size: 18),
                            label: const Text('MY TEAM CSV ONLY'),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const AppFooter(),
                ],
              ),
            ),
    );
  }
}
