import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';
import '../services/supabase_service.dart';
import '../services/ai_analysis_engine.dart';
import '../widgets/app_header.dart';
import 'squads_screen.dart';
import 'export_screen.dart';
import 'dashboard_screen.dart';

class AnalysisScreen extends StatefulWidget {
  final String roomCode;

  const AnalysisScreen({super.key, required this.roomCode});

  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends State<AnalysisScreen> {
  List<TeamAnalysisResult> _analysis = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAnalysis();
  }

  Future<void> _loadAnalysis() async {
    final room = await SupabaseService().getRoomByCode(widget.roomCode);
    if (!mounted) return;
    if (room != null) {
      final results = AiAnalysisEngine.analyzeSquads(room.teams, room.sport);
      setState(() {
        _analysis = results;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppHeader(
        title: 'SQUAD ANALYSIS',
        subtitle: 'ROOM ${widget.roomCode}',
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined, color: AppColors.gold, size: 20),
            tooltip: 'Export',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => ExportScreen(roomCode: widget.roomCode)),
              );
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.gold))
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Top Title Card
                  Container(
                    padding: const EdgeInsets.all(20),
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
                        const Text('🤖', style: TextStyle(fontSize: 32)),
                        const SizedBox(height: 8),
                        Text(
                          'AI SQUAD EVALUATION',
                          style: GoogleFonts.bebasNeue(
                            fontSize: 26,
                            letterSpacing: 2.0,
                            color: AppColors.gold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Comprehensive squad ratings, best predicted XI, strengths, weaknesses, and value picks calculated for every franchise.',
                          style: TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),

                        // Action buttons row
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => SquadsScreen(roomCode: widget.roomCode),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.view_agenda_outlined, size: 16),
                                label: const Text('VIEW SQUADS'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  side: const BorderSide(color: AppColors.border),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => ExportScreen(roomCode: widget.roomCode),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.download_rounded, size: 16),
                                label: const Text('EXPORT XLSX'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  Text(
                    'CHAMPIONSHIP RANKINGS',
                    style: GoogleFonts.spaceMono(
                      color: AppColors.textMuted,
                      fontSize: 11,
                      letterSpacing: 2.0,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Team Analysis Cards
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _analysis.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 14),
                    itemBuilder: (context, index) {
                      final item = _analysis[index];
                      return _buildTeamCard(item, index);
                    },
                  ),
                  const SizedBox(height: 24),

                  // Bottom Button to Dashboard
                  SizedBox(
                    height: 48,
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.of(context).pushAndRemoveUntil(
                          MaterialPageRoute(builder: (_) => const DashboardScreen()),
                          (route) => false,
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.gold,
                        side: const BorderSide(color: AppColors.gold),
                      ),
                      child: const Text('BACK TO DASHBOARD'),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildTeamCard(TeamAnalysisResult item, int index) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: item.rank == 1
              ? AppColors.gold.withOpacity(0.6)
              : AppColors.border,
          width: item.rank == 1 ? 1.5 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Rank, Team Name, Overall Score
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: item.rank == 1
                          ? AppColors.gold.withOpacity(0.2)
                          : Colors.white.withOpacity(0.06),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: item.rank == 1 ? AppColors.gold : AppColors.border,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        '#${item.rank}',
                        style: GoogleFonts.spaceMono(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          color: item.rank == 1 ? AppColors.gold : Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.team.teamName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        item.title,
                        style: TextStyle(
                          fontSize: 11,
                          color: item.rank == 1 ? AppColors.gold : AppColors.textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              // Overall Score Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: item.rank == 1
                      ? AppColors.gold.withOpacity(0.2)
                      : AppColors.surfaceLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: item.rank == 1 ? AppColors.gold : AppColors.border,
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      '${item.overallScore}',
                      style: GoogleFonts.spaceMono(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: item.rank == 1 ? AppColors.gold : Colors.white,
                      ),
                    ),
                    const Text('SCORE / 100', style: TextStyle(fontSize: 8, color: AppColors.textMuted)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Rating Bars: Batting, Bowling, Balance
          Row(
            children: [
              _buildRatingMeter('Batting', item.battingRating, AppColors.blueLight),
              const SizedBox(width: 8),
              _buildRatingMeter('Bowling', item.bowlingRating, AppColors.gold),
              const SizedBox(width: 8),
              _buildRatingMeter('Balance', item.balanceRating, AppColors.greenLight),
            ],
          ),
          const SizedBox(height: 14),

          // Key Strengths
          if (item.strengths.isNotEmpty) ...[
            const Text(
              'KEY STRENGTHS',
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.greenLight),
            ),
            const SizedBox(height: 4),
            ...item.strengths.map(
              (s) => Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('✓ ', style: TextStyle(color: AppColors.greenLight, fontSize: 11)),
                    Expanded(
                      child: Text(s, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],

          // Weaknesses
          if (item.weaknesses.isNotEmpty) ...[
            const Text(
              'AREAS OF CONCERN',
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.coralLight),
            ),
            const SizedBox(height: 4),
            ...item.weaknesses.map(
              (w) => Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('! ', style: TextStyle(color: AppColors.coralLight, fontSize: 11)),
                    Expanded(
                      child: Text(w, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],

          // Value Pick & Overpay
          Row(
            children: [
              if (item.mostValuablePick?.player != null)
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.green.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.green.withOpacity(0.25)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('BEST VALUE PICK', style: TextStyle(fontSize: 8, color: AppColors.greenLight, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 2),
                        Text(
                          item.mostValuablePick!.player!.name,
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          Formatters.formatCurrency(item.mostValuablePick!.pricePaidLakhs),
                          style: GoogleFonts.spaceMono(fontSize: 9, color: AppColors.greenLight),
                        ),
                      ],
                    ),
                  ),
                ),
              if (item.mostValuablePick != null && item.biggestOverpay != null)
                const SizedBox(width: 8),
              if (item.biggestOverpay?.player != null)
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.coral.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.coral.withOpacity(0.25)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('BIGGEST PREMIUM', style: TextStyle(fontSize: 8, color: AppColors.coralLight, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 2),
                        Text(
                          item.biggestOverpay!.player!.name,
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          Formatters.formatCurrency(item.biggestOverpay!.pricePaidLakhs),
                          style: GoogleFonts.spaceMono(fontSize: 9, color: AppColors.coralLight),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRatingMeter(String label, int value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.02),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(label, style: const TextStyle(fontSize: 9, color: AppColors.textMuted)),
                Text(
                  '$value',
                  style: GoogleFonts.spaceMono(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: (value / 100.0).clamp(0.0, 1.0),
                minHeight: 4,
                backgroundColor: Colors.white.withOpacity(0.06),
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
