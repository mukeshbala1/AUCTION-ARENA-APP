import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import '../core/config/auction_modes.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';
import '../models/player.dart';
import '../models/room.dart';
import '../services/supabase_service.dart';
import '../services/ai_analysis_engine.dart';
import '../widgets/app_header.dart';
import '../widgets/app_footer.dart';
import '../widgets/player_avatar.dart';
import 'squads_screen.dart';
import 'export_screen.dart';
import 'dashboard_screen.dart';

class _ServerRankedTeam {
  final int rank;
  final String teamName;
  final String predictedFinish;
  final int overallScore;
  final List<String> strengths;
  final List<String> weaknesses;
  final List<String> bestXi;
  final String analysis;

  const _ServerRankedTeam({
    required this.rank,
    required this.teamName,
    required this.predictedFinish,
    required this.overallScore,
    required this.strengths,
    required this.weaknesses,
    required this.bestXi,
    required this.analysis,
  });

  factory _ServerRankedTeam.fromJson(Map<String, dynamic> json, int idx) {
    return _ServerRankedTeam(
      rank: (json['rank'] as num?)?.toInt() ?? (idx + 1),
      teamName: json['team_name']?.toString() ?? 'Team ${idx + 1}',
      predictedFinish: json['predicted_finish']?.toString() ?? 'Contender',
      overallScore: (json['overall_score'] as num?)?.round() ?? 0,
      strengths: (json['strengths'] is List)
          ? (json['strengths'] as List).map((e) => e.toString()).toList()
          : const [],
      weaknesses: (json['weaknesses'] is List)
          ? (json['weaknesses'] as List).map((e) => e.toString()).toList()
          : const [],
      bestXi: (json['best_xi'] is List)
          ? (json['best_xi'] as List).map((e) => e.toString()).toList()
          : const [],
      analysis: json['analysis']?.toString() ?? '',
    );
  }
}

class _ServerHighlightPick {
  final String playerName;
  final String teamName;
  final int pricePaid;
  final String reason;

  const _ServerHighlightPick({
    required this.playerName,
    required this.teamName,
    required this.pricePaid,
    required this.reason,
  });

  factory _ServerHighlightPick.fromJson(Map<String, dynamic> json) {
    return _ServerHighlightPick(
      playerName: json['player_name']?.toString() ?? '',
      teamName: json['team_name']?.toString() ?? '',
      pricePaid: (json['price_paid'] as num?)?.round() ?? 0,
      reason: json['reason']?.toString() ?? '',
    );
  }
}

class AnalysisScreen extends StatefulWidget {
  final String roomCode;

  const AnalysisScreen({super.key, required this.roomCode});

  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends State<AnalysisScreen> {
  Room? _room;
  final Map<String, Player> _playersByName = {};

  // Unified authoritative server snapshot (matches Web AnalysisPage)
  List<_ServerRankedTeam> _serverRankings = [];
  String? _tournamentSummary;
  _ServerHighlightPick? _mostValuablePick;
  _ServerHighlightPick? _biggestOverpay;
  String? _scoringVersion;

  // Offline fallback
  List<TeamAnalysisResult> _localAnalysis = [];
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
      for (final t in room.teams) {
        for (final pick in t.picks) {
          final p = pick.player;
          if (p != null) {
            _playersByName[p.name.trim().toLowerCase()] = p;
          }
        }
      }
    }

    // 1. Prefer the authoritative server endpoint so Web & App match identically
    try {
      final uri = Uri.parse(
        '${AuctionModes.apiBaseUrl}/api/analysis/${Uri.encodeComponent(widget.roomCode.toUpperCase())}',
      );
      final token = SupabaseService().client.auth.currentSession?.accessToken;
      final res = await http
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              if (token != null && token.isNotEmpty)
                'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 25));

      if (res.statusCode == 200) {
        final json = jsonDecode(res.body) as Map<String, dynamic>;
        final rawRanked = json['ranked_teams'];
        if (rawRanked is List && rawRanked.isNotEmpty) {
          final parsed = <_ServerRankedTeam>[];
          for (var i = 0; i < rawRanked.length; i++) {
            final item = rawRanked[i];
            if (item is Map) {
              parsed.add(
                _ServerRankedTeam.fromJson(
                  Map<String, dynamic>.from(item),
                  i,
                ),
              );
            }
          }
          if (!mounted) return;
          setState(() {
            _room = room;
            _serverRankings = parsed;
            _tournamentSummary = json['tournament_summary']?.toString();
            _scoringVersion = json['scoring_version']?.toString();
            if (json['most_valuable_pick'] is Map) {
              _mostValuablePick = _ServerHighlightPick.fromJson(
                Map<String, dynamic>.from(json['most_valuable_pick'] as Map),
              );
            }
            if (json['biggest_overpay'] is Map) {
              _biggestOverpay = _ServerHighlightPick.fromJson(
                Map<String, dynamic>.from(json['biggest_overpay'] as Map),
              );
            }
            _isLoading = false;
          });
          return;
        }
      }
    } catch (e) {
      debugPrint('Server analysis unavailable, using local fallback: $e');
    }

    // 2. Fallback to local engine if server is unreachable or room still active
    if (!mounted) return;
    setState(() {
      _room = room;
      _localAnalysis =
          room != null ? AiAnalysisEngine.analyzeSquads(room.teams, room.sport) : [];
      _isLoading = false;
    });
  }

  Player? _findPlayer(String name) => _playersByName[name.trim().toLowerCase()];

  @override
  Widget build(BuildContext context) {
    final usingServer = _serverRankings.isNotEmpty;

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
                MaterialPageRoute(
                    builder: (_) => ExportScreen(roomCode: widget.roomCode)),
              );
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: AppColors.gold),
                  SizedBox(height: 12),
                  Text(
                    'Loading official squad rankings...',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                  ),
                ],
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header Card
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
                        if (_scoringVersion != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 2, bottom: 4),
                            child: Text(
                              'OFFICIAL SNAPSHOT · v$_scoringVersion',
                              style: GoogleFonts.spaceMono(
                                fontSize: 9,
                                letterSpacing: 1.4,
                                color: AppColors.greenLight,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        const SizedBox(height: 4),
                        Text(
                          _tournamentSummary?.isNotEmpty == true
                              ? _tournamentSummary!
                              : 'Comprehensive squad ratings, best predicted XI, strengths, weaknesses, and value picks for every franchise.',
                          style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                              height: 1.4),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          SquadsScreen(roomCode: widget.roomCode),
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
                                      builder: (_) =>
                                          ExportScreen(roomCode: widget.roomCode),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.download_rounded, size: 16),
                                label: const Text('EXPORT'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Server Highlights Row
                  if (usingServer &&
                      (_mostValuablePick != null || _biggestOverpay != null)) ...[
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        if (_mostValuablePick != null &&
                            _mostValuablePick!.playerName.isNotEmpty)
                          Expanded(
                            child: _buildServerHighlightCard(
                              title: 'MOST VALUABLE PICK',
                              pick: _mostValuablePick!,
                              color: AppColors.greenLight,
                            ),
                          ),
                        if (_mostValuablePick != null && _biggestOverpay != null)
                          const SizedBox(width: 8),
                        if (_biggestOverpay != null &&
                            _biggestOverpay!.playerName.isNotEmpty)
                          Expanded(
                            child: _buildServerHighlightCard(
                              title: 'BIGGEST PREMIUM',
                              pick: _biggestOverpay!,
                              color: AppColors.coralLight,
                            ),
                          ),
                      ],
                    ),
                  ],

                  const SizedBox(height: 20),
                  Text(
                    'CHAMPIONSHIP RANKINGS (${_room?.modeLabel.toUpperCase() ?? "ARENA"})',
                    style: GoogleFonts.spaceMono(
                      color: AppColors.textMuted,
                      fontSize: 10,
                      letterSpacing: 1.8,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),

                  if (usingServer)
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _serverRankings.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 14),
                      itemBuilder: (context, index) =>
                          _buildServerTeamCard(_serverRankings[index]),
                    )
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _localAnalysis.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 14),
                      itemBuilder: (context, index) =>
                          _buildLocalTeamCard(_localAnalysis[index]),
                    ),

                  const SizedBox(height: 24),
                  SizedBox(
                    height: 48,
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.of(context).pushAndRemoveUntil(
                          MaterialPageRoute(
                              builder: (_) => const DashboardScreen()),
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
                  const AppFooter(),
                ],
              ),
            ),
    );
  }

  Widget _buildServerHighlightCard({
    required String title,
    required _ServerHighlightPick pick,
    required Color color,
  }) {
    final player = _findPlayer(pick.playerName);
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          PlayerAvatar(
            player: player,
            size: 36,
            border: Border.all(color: color.withOpacity(0.5), width: 1.2),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        fontSize: 7.5, color: color, fontWeight: FontWeight.bold)),
                const SizedBox(height: 2),
                Text(
                  pick.playerName,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                Text(
                  '${pick.teamName} · ${Formatters.formatCurrency(pick.pricePaid)}',
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.spaceMono(fontSize: 8.5, color: color),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServerTeamCard(_ServerRankedTeam item) {
    final isTop = item.rank == 1;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isTop ? AppColors.gold.withOpacity(0.6) : AppColors.border,
          width: isTop ? 1.5 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: isTop
                      ? AppColors.gold.withOpacity(0.2)
                      : Colors.white.withOpacity(0.06),
                  shape: BoxShape.circle,
                  border: Border.all(color: isTop ? AppColors.gold : AppColors.border),
                ),
                alignment: Alignment.center,
                child: Text(
                  '#${item.rank}',
                  style: GoogleFonts.spaceMono(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: isTop ? AppColors.gold : Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.teamName,
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white),
                    ),
                    Text(
                      item.predictedFinish,
                      style: TextStyle(
                        fontSize: 11,
                        color: isTop ? AppColors.gold : AppColors.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: isTop
                      ? AppColors.gold.withOpacity(0.2)
                      : AppColors.surfaceLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: isTop ? AppColors.gold : AppColors.border),
                ),
                child: Column(
                  children: [
                    Text(
                      '${item.overallScore}',
                      style: GoogleFonts.spaceMono(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: isTop ? AppColors.gold : Colors.white,
                      ),
                    ),
                    const Text('SCORE / 100',
                        style: TextStyle(fontSize: 8, color: AppColors.textMuted)),
                  ],
                ),
              ),
            ],
          ),
          if (item.analysis.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              item.analysis,
              style: const TextStyle(
                  fontSize: 12, color: AppColors.textSecondary, height: 1.4),
            ),
          ],
          if (item.strengths.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text('KEY STRENGTHS',
                style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: AppColors.greenLight)),
            const SizedBox(height: 4),
            ...item.strengths.map(
              (s) => Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('✓ ',
                        style: TextStyle(color: AppColors.greenLight, fontSize: 11)),
                    Expanded(
                        child: Text(s,
                            style: const TextStyle(
                                fontSize: 11, color: AppColors.textSecondary))),
                  ],
                ),
              ),
            ),
          ],
          if (item.weaknesses.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Text('AREAS OF CONCERN',
                style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: AppColors.coralLight)),
            const SizedBox(height: 4),
            ...item.weaknesses.map(
              (w) => Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('! ',
                        style: TextStyle(color: AppColors.coralLight, fontSize: 11)),
                    Expanded(
                        child: Text(w,
                            style: const TextStyle(
                                fontSize: 11, color: AppColors.textSecondary))),
                  ],
                ),
              ),
            ),
          ],
          if (item.bestXi.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text('BEST PLAYING XI',
                style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: AppColors.gold)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: item.bestXi.map((name) {
                final player = _findPlayer(name);
                return Container(
                  padding: const EdgeInsets.fromLTRB(4, 4, 8, 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.04),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      PlayerAvatar(player: player, size: 22),
                      const SizedBox(width: 6),
                      Text(
                        name,
                        style: const TextStyle(
                            fontSize: 10.5,
                            color: Colors.white,
                            fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLocalTeamCard(TeamAnalysisResult item) {
    final isTop = item.rank == 1;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isTop ? AppColors.gold.withOpacity(0.6) : AppColors.border,
          width: isTop ? 1.5 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '#${item.rank} ${item.team.teamName}',
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white),
                    ),
                    Text(
                      item.title,
                      style: TextStyle(
                        fontSize: 11,
                        color: isTop ? AppColors.gold : AppColors.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${item.overallScore}/100',
                style: GoogleFonts.spaceMono(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: isTop ? AppColors.gold : Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildRatingMeter('Batting', item.battingRating, AppColors.blueLight),
              const SizedBox(width: 8),
              _buildRatingMeter('Bowling', item.bowlingRating, AppColors.gold),
              const SizedBox(width: 8),
              _buildRatingMeter('Balance', item.balanceRating, AppColors.greenLight),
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
