import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../models/room_team.dart';
import '../../models/squad_pick.dart';
import 'formatters.dart';

class SquadExporter {
  static String _convertListToCsv(List<List<dynamic>> rows) {
    return rows.map((row) {
      return row.map((item) {
        final val = item?.toString() ?? '';
        if (val.contains(',') || val.contains('"') || val.contains('\n')) {
          return '"${val.replaceAll('"', '""')}"';
        }
        return val;
      }).join(',');
    }).join('\n');
  }

  static Future<void> exportAllSquads(List<RoomTeam> teams, String roomCode) async {
    final List<List<dynamic>> rows = [
      [
        'Team Name',
        '#',
        'Player Name',
        'Role',
        'Country',
        'Overseas',
        'Capped',
        'Base Price',
        'Sold Price',
        'Matches',
        'Runs/Points',
        'Wickets/Tackles',
        'Average',
        'Strike Rate',
      ]
    ];

    for (final team in teams) {
      int index = 1;
      for (final SquadPick pick in team.picks) {
        final p = pick.player;
        final stats = p?.statsTotalIpl ?? p?.statsLastIpl ?? {};
        rows.add([
          team.teamName,
          index++,
          p?.name ?? 'Unknown',
          p?.role ?? '—',
          p?.country ?? '—',
          p?.isOverseas == true ? 'Yes' : 'No',
          p?.isCapped == true ? 'Capped' : 'Uncapped',
          Formatters.formatCurrency(p?.basePriceLakhs ?? 0),
          Formatters.formatCurrency(pick.pricePaidLakhs),
          stats['matches'] ?? 0,
          stats['runs'] ?? stats['raid_points'] ?? stats['goals'] ?? 0,
          stats['wickets'] ?? stats['tackle_points'] ?? stats['assists'] ?? 0,
          stats['average'] ?? stats['rating'] ?? 0,
          stats['strike_rate'] ?? stats['pass_accuracy'] ?? 0,
        ]);
      }
    }

    final csvData = _convertListToCsv(rows);
    final tempDir = await getTemporaryDirectory();
    final file = File('${tempDir.path}/AuctionArena_Squads_$roomCode.csv');
    await file.writeAsString(csvData);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        subject: 'Auction Arena - Room $roomCode Squads Export',
      ),
    );
  }

  static Future<void> exportMyTeam(RoomTeam team, String roomCode) async {
    final List<List<dynamic>> rows = [
      [
        '#',
        'Player Name',
        'Role',
        'Country',
        'Overseas',
        'Capped',
        'Base Price',
        'Price Paid',
        'Batting Style',
        'Bowling Style',
      ]
    ];

    int index = 1;
    for (final SquadPick pick in team.picks) {
      final p = pick.player;
      rows.add([
        index++,
        p?.name ?? 'Unknown',
        p?.role ?? '—',
        p?.country ?? '—',
        p?.isOverseas == true ? 'Yes' : 'No',
        p?.isCapped == true ? 'Capped' : 'Uncapped',
        Formatters.formatCurrency(p?.basePriceLakhs ?? 0),
        Formatters.formatCurrency(pick.pricePaidLakhs),
        Formatters.formatStyle(p?.battingStyle),
        Formatters.formatStyle(p?.bowlingStyle),
      ]);
    }

    final csvData = _convertListToCsv(rows);
    final tempDir = await getTemporaryDirectory();
    final sanitizedTeam = team.teamName.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_');
    final file = File('${tempDir.path}/AuctionArena_${sanitizedTeam}_$roomCode.csv');
    await file.writeAsString(csvData);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        subject: 'Auction Arena - ${team.teamName} Squad Export',
      ),
    );
  }
}
