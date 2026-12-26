import 'dart:math';
import '../models/room_team.dart';
import '../models/squad_pick.dart';
import '../models/player.dart';
import '../core/utils/formatters.dart';

class TeamAnalysisResult {
  final RoomTeam team;
  final int rank;
  final int overallScore;
  final String title;
  final List<String> strengths;
  final List<String> weaknesses;
  final List<SquadPick> bestXi;
  final SquadPick? mostValuablePick;
  final SquadPick? biggestOverpay;
  final int battingRating;
  final int bowlingRating;
  final int balanceRating;

  TeamAnalysisResult({
    required this.team,
    required this.rank,
    required this.overallScore,
    required this.title,
    required this.strengths,
    required this.weaknesses,
    required this.bestXi,
    this.mostValuablePick,
    this.biggestOverpay,
    required this.battingRating,
    required this.bowlingRating,
    required this.balanceRating,
  });
}

class AiAnalysisEngine {
  static List<TeamAnalysisResult> analyzeSquads(List<RoomTeam> teams, String sport) {
    final List<Map<String, dynamic>> rawScores = [];

    for (final team in teams) {
      final picks = team.picks;
      if (picks.isEmpty) {
        rawScores.add({
          'team': team,
          'score': 20,
          'batting': 20,
          'bowling': 20,
          'balance': 20,
          'strengths': ['Clean slate squad'],
          'weaknesses': ['Squad has no purchased players'],
          'bestXi': <SquadPick>[],
          'mvp': null,
          'overpay': null,
        });
        continue;
      }

      int batScore = 0;
      int bowlScore = 0;
      SquadPick? mvp;
      double bestValueRatio = -1;
      SquadPick? overpay;
      double worstValueRatio = 999999;

      int batCount = 0;
      int bowlCount = 0;
      int arCount = 0;
      int wkCount = 0;
      int overseasCount = 0;

      for (final pick in picks) {
        final p = pick.player;
        if (p == null) continue;

        if (p.isOverseas) overseasCount++;

        final rating = _calculatePlayerRating(p, sport);

        final role = Formatters.normalizeRole(p.role);
        if (role == 'batsman' || role == 'st' || role == 'lw' || role == 'rw') {
          batCount++;
          batScore += rating;
        } else if (role == 'bowler' || role == 'cb' || role == 'lb' || role == 'rb' || role == 'defender') {
          bowlCount++;
          bowlScore += rating;
        } else if (role == 'allrounder' || role == 'cm' || role == 'cdm') {
          arCount++;
          batScore += (rating * 0.5).toInt();
          bowlScore += (rating * 0.5).toInt();
        } else if (role == 'wicketkeeper' || role == 'gk' || role == 'raider') {
          wkCount++;
          batScore += (rating * 0.6).toInt();
        }

        // Value evaluation (Rating / Price paid)
        final priceLakhs = max(1, pick.pricePaidLakhs);
        final valueRatio = (rating * 1000.0) / priceLakhs;

        if (valueRatio > bestValueRatio) {
          bestValueRatio = valueRatio;
          mvp = pick;
        }

        final basePrice = max(1, p.basePriceLakhs);
        final priceInflation = priceLakhs / basePrice;
        if (priceInflation > 2.5 && (valueRatio < worstValueRatio)) {
          worstValueRatio = valueRatio;
          overpay = pick;
        }
      }

      // Balance & Penalties
      final strengths = <String>[];
      final weaknesses = <String>[];

      int balance = 75;
      if (batCount >= 4) {
        strengths.add('Deep batting lineup with dependable top-order');
        balance += 5;
      } else {
        weaknesses.add('Thin batting depth; vulnerable to early collapse');
        balance -= 10;
      }

      if (bowlCount >= 4) {
        strengths.add('Lethal bowling attack across pace and spin');
        balance += 5;
      } else {
        weaknesses.add('Lacks wicket-taking options in specialist bowling');
        balance -= 10;
      }

      if (arCount >= 2) {
        strengths.add('High flexibility with multiple quality all-rounders');
        balance += 6;
      } else {
        weaknesses.add('Low all-round options limits tactical balance');
      }

      if (overseasCount > 0 && overseasCount <= 8) {
        strengths.add('Optimal utilization of overseas talent quota');
      }

      if (wkCount == 0) {
        weaknesses.add('No specialist wicketkeeper or goalkeeper');
      }

      final normalizedBatting = min(99, max(30, (batScore / max(1, batCount + arCount)).toInt() + 15));
      final normalizedBowling = min(99, max(30, (bowlScore / max(1, bowlCount + arCount)).toInt() + 15));
      final normalizedBalance = min(99, max(30, balance));

      int overall = ((normalizedBatting * 0.35) +
              (normalizedBowling * 0.35) +
              (normalizedBalance * 0.30))
          .toInt();
      overall = min(99, max(35, overall));

      // Select Best Playing XI
      final sortedPicks = List<SquadPick>.from(picks)
        ..sort((a, b) => (_calculatePlayerRating(b.player, sport))
            .compareTo(_calculatePlayerRating(a.player, sport)));
      final bestXi = sortedPicks.take(11).toList();

      rawScores.add({
        'team': team,
        'score': overall,
        'batting': normalizedBatting,
        'bowling': normalizedBowling,
        'balance': normalizedBalance,
        'strengths': strengths.take(3).toList(),
        'weaknesses': weaknesses.take(2).toList(),
        'bestXi': bestXi,
        'mvp': mvp,
        'overpay': overpay,
      });
    }

    // Rank from highest to lowest score
    rawScores.sort((a, b) => (b['score'] as int).compareTo(a['score'] as int));

    final results = <TeamAnalysisResult>[];
    for (int i = 0; i < rawScores.length; i++) {
      final r = rawScores[i];
      final rank = i + 1;
      String title = 'Championship Contender';
      if (rank == 1) {
        title = 'Favorite for Title 🏆';
      } else if (rank == 2) {
        title = 'Top Contender 🥈';
      } else if (rank == 3) {
        title = 'Playoff Ready 🥉';
      } else if (rank > 4) {
        title = 'Rebuilding Squad ⚡';
      }

      results.add(TeamAnalysisResult(
        team: r['team'] as RoomTeam,
        rank: rank,
        overallScore: r['score'] as int,
        title: title,
        strengths: r['strengths'] as List<String>,
        weaknesses: r['weaknesses'] as List<String>,
        bestXi: r['bestXi'] as List<SquadPick>,
        mostValuablePick: r['mvp'] as SquadPick?,
        biggestOverpay: r['overpay'] as SquadPick?,
        battingRating: r['batting'] as int,
        bowlingRating: r['bowling'] as int,
        balanceRating: r['balance'] as int,
      ));
    }

    return results;
  }

  static int _calculatePlayerRating(Player? p, String sport) {
    if (p == null) return 50;
    int base = 50;

    final stats = p.statsTotalIpl.isNotEmpty ? p.statsTotalIpl : p.statsLastIpl;

    final runs = (stats['runs'] as num?)?.toInt() ?? 0;
    final wkts = (stats['wickets'] as num?)?.toInt() ?? 0;
    final avg = (stats['average'] as num?)?.toDouble() ?? 0.0;
    final sr = (stats['strike_rate'] as num?)?.toDouble() ?? 0.0;

    if (runs > 3000) base += 25;
    else if (runs > 1500) base += 18;
    else if (runs > 500) base += 10;

    if (wkts > 100) base += 25;
    else if (wkts > 50) base += 18;
    else if (wkts > 20) base += 10;

    if (avg > 35) base += 8;
    if (sr > 140) base += 8;

    if (p.isCapped) base += 5;
    if (p.basePriceLakhs >= 200) base += 5;

    return min(98, max(45, base));
  }
}
