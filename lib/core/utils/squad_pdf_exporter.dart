import 'dart:io';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import '../../models/player.dart';
import '../../models/room.dart';
import '../../models/room_team.dart';
import '../../models/squad_pick.dart';
import '../config/auction_modes.dart';
import 'player_image_resolver.dart';

/// Visual A4-landscape PDF squad exporter mirroring
/// frontend/src/lib/squadPdfExport.js & squadDisplay.js.
class SquadPdfExporter {
  static final PdfColor _bgColor = PdfColor.fromHex('#0B0B14');
  static final PdfColor _cardColor = PdfColor.fromHex('#151525');
  static final PdfColor _borderColor = PdfColor.fromHex('#2B2A40');
  static final PdfColor _gold = PdfColor.fromHex('#F2A623');
  static final PdfColor _muted = PdfColor.fromHex('#9CA3AF');
  static final PdfColor _white = PdfColors.white;

  static PdfColor _roleColor(String roleCode) {
    switch (roleCode) {
      case 'BAT':
        return PdfColor.fromHex('#60A5FA');
      case 'BOWL':
        return PdfColor.fromHex('#F87171');
      case 'ALL':
        return PdfColor.fromHex('#4CAF7D');
      case 'WK':
        return PdfColor.fromHex('#F2A623');
      default:
        return PdfColor.fromHex('#94A3B8');
    }
  }

  static String _formatInr(int lakhs) {
    if (lakhs <= 0) return 'Rs 0 L';
    if (lakhs >= 100) {
      return 'Rs ${(lakhs / 100).toStringAsFixed(2)} Cr';
    }
    return 'Rs $lakhs L';
  }

  static String _sanitize(String raw, [String fallback = 'Team']) {
    final cleaned = raw
        .trim()
        .replaceAll(RegExp(r'[^a-zA-Z0-9_-]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
    if (cleaned.isEmpty) return fallback;
    return cleaned.length > 40 ? cleaned.substring(0, 40) : cleaned;
  }

  static ({int cols, int rows}) _computeGrid(int count) {
    if (count <= 1) return (cols: 1, rows: 1);
    if (count <= 5) return (cols: count, rows: 1);
    if (count == 6) return (cols: 3, rows: 2);
    if (count <= 8) return (cols: 4, rows: 2);
    if (count <= 10) return (cols: 5, rows: 2);
    if (count <= 12) return (cols: 4, rows: 3);
    if (count <= 15) return (cols: 5, rows: 3);
    if (count <= 20) return (cols: 5, rows: 4);
    if (count <= 25) return (cols: 5, rows: 5);
    return (cols: 6, rows: (count / 6).ceil());
  }

  static Future<Uint8List?> _fetchImageBytes(Player? player) async {
    final resolved = PlayerImageResolver.resolvePlayerPhoto(player);
    if (resolved.isEmpty) return null;
    final candidates = PlayerImageResolver.getCandidateUrls(
      resolved,
      forPdf: true,
    );

    for (final url in candidates) {
      try {
        final res = await http
            .get(Uri.parse(url))
            .timeout(const Duration(seconds: 6));
        if (res.statusCode == 200 && res.bodyBytes.length > 400) {
          final ct = (res.headers['content-type'] ?? '').toLowerCase();
          if (ct.contains('jpeg') ||
              ct.contains('jpg') ||
              ct.contains('png') ||
              ct.contains('image/')) {
            return res.bodyBytes;
          }
        }
      } catch (_) {}
    }
    return null;
  }

  static Future<Map<String, pw.MemoryImage>> _prefetchPhotos(
    List<RoomTeam> teams,
  ) async {
    final uniquePlayers = <String, Player>{};
    for (final team in teams) {
      for (final pick in team.picks) {
        final p = pick.player;
        if (p != null) uniquePlayers[p.id] = p;
      }
    }

    final result = <String, pw.MemoryImage>{};
    final entries = uniquePlayers.entries.toList();

    // Fetch in small batches to avoid overwhelming network/proxy
    const batchSize = 6;
    for (var i = 0; i < entries.length; i += batchSize) {
      final batch = entries.skip(i).take(batchSize).toList();
      final fetched = await Future.wait(
        batch.map((e) async {
          final bytes = await _fetchImageBytes(e.value);
          if (bytes == null) return null;
          try {
            return MapEntry(e.key, pw.MemoryImage(bytes));
          } catch (_) {
            return null;
          }
        }),
      );
      for (final item in fetched) {
        if (item != null) result[item.key] = item.value;
      }
    }
    return result;
  }

  static pw.Widget _buildTeamPage({
    required RoomTeam team,
    required Room room,
    required Map<String, pw.MemoryImage> photoMap,
  }) {
    final mode = AuctionModes.getMode(room.sport);
    final picks = team.picks;
    final spent = picks.fold<int>(0, (sum, p) => sum + p.pricePaidLakhs);
    final overseas = picks.where((p) => p.player?.isOverseas == true).length;
    final grid = _computeGrid(picks.length);
    final allPlayers = picks.map((p) => p.player).whereType<Player>().toList();
    final attributions = PlayerImageResolver.getAttributionsForPlayers(allPlayers);

    return pw.Container(
      color: _bgColor,
      padding: const pw.EdgeInsets.all(20),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          // Header Row
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: pw.BoxDecoration(
              color: _cardColor,
              borderRadius: pw.BorderRadius.circular(10),
              border: pw.Border.all(color: _gold, width: 1),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      team.teamName.toUpperCase(),
                      style: pw.TextStyle(
                        color: _gold,
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      '${mode.label}  |  ROOM ${room.code}  |  AUCTION ARENA',
                      style: pw.TextStyle(color: _muted, fontSize: 8),
                    ),
                  ],
                ),
                pw.Row(
                  children: [
                    _metricPill('PLAYERS', '${picks.length}/${room.squadLimit}'),
                    pw.SizedBox(width: 8),
                    _metricPill('OVERSEAS', '$overseas/${room.maxOverseas}'),
                    pw.SizedBox(width: 8),
                    _metricPill('SPENT', _formatInr(spent)),
                    pw.SizedBox(width: 8),
                    _metricPill('PURSE LEFT', _formatInr(team.purseRemainingLakhs)),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 12),

          // Player Card Grid
          pw.Expanded(
            child: picks.isEmpty
                ? pw.Center(
                    child: pw.Text(
                      'NO PLAYERS IN THIS SQUAD',
                      style: pw.TextStyle(color: _muted, fontSize: 14),
                    ),
                  )
                : pw.GridView(
                    crossAxisCount: grid.cols,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: grid.rows >= 4 ? 1.55 : 1.15,
                    children: picks
                        .map((pick) => _buildPlayerTile(pick, photoMap))
                        .toList(),
                  ),
          ),

          // Footer & CC Attribution
          pw.SizedBox(height: 6),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Generated by Auction Arena  •  auctionarena.org',
                style: pw.TextStyle(color: _muted, fontSize: 7),
              ),
              if (attributions.isNotEmpty)
                pw.Expanded(
                  child: pw.Text(
                    attributions
                        .map((a) => '${a.playerName}: ${a.creator} (${a.licenseLabel})')
                        .join(' · '),
                    textAlign: pw.TextAlign.right,
                    style: pw.TextStyle(color: _muted, fontSize: 6.2),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _metricPill(String label, String value) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: pw.BoxDecoration(
        color: PdfColor.fromHex('#0F0F1C'),
        borderRadius: pw.BorderRadius.circular(6),
        border: pw.Border.all(color: _borderColor, width: 0.7),
      ),
      child: pw.Column(
        children: [
          pw.Text(label, style: pw.TextStyle(color: _muted, fontSize: 6)),
          pw.Text(
            value,
            style: pw.TextStyle(
              color: _gold,
              fontSize: 9,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildPlayerTile(
    SquadPick pick,
    Map<String, pw.MemoryImage> photoMap,
  ) {
    final p = pick.player;
    final roleCode = PlayerImageResolver.normalizeRoleCode(p?.role);
    final roleColor = _roleColor(roleCode);
    final photo = p != null ? photoMap[p.id] : null;
    final name = p?.name ?? 'Unknown';
    final initials = name
        .split(' ')
        .where((s) => s.isNotEmpty)
        .take(2)
        .map((s) => s[0].toUpperCase())
        .join();

    return pw.Container(
      padding: const pw.EdgeInsets.all(6),
      decoration: pw.BoxDecoration(
        color: _cardColor,
        borderRadius: pw.BorderRadius.circular(8),
        border: pw.Border.all(color: _borderColor, width: 0.8),
      ),
      child: pw.Row(
        children: [
          pw.Container(
            width: 38,
            height: 38,
            decoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#1B1C2C'),
              borderRadius: pw.BorderRadius.circular(19),
              border: pw.Border.all(color: roleColor, width: 1.2),
            ),
            child: photo != null
                ? pw.ClipOval(
                    child: pw.Image(photo, fit: pw.BoxFit.cover),
                  )
                : pw.Center(
                    child: pw.Text(
                      initials.isNotEmpty ? initials : 'P',
                      style: pw.TextStyle(
                        color: roleColor,
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ),
          ),
          pw.SizedBox(width: 6),
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              mainAxisAlignment: pw.MainAxisAlignment.center,
              children: [
                pw.Text(
                  name,
                  maxLines: 1,
                  style: pw.TextStyle(
                    color: _white,
                    fontSize: 8.5,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Row(
                  children: [
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 1,
                      ),
                      decoration: pw.BoxDecoration(
                        borderRadius: pw.BorderRadius.circular(4),
                        border: pw.Border.all(color: roleColor, width: 0.6),
                      ),
                      child: pw.Text(
                        roleCode,
                        style: pw.TextStyle(
                          color: roleColor,
                          fontSize: 5.5,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ),
                    if (p?.isOverseas == true) ...[
                      pw.SizedBox(width: 3),
                      pw.Text(
                        'OS',
                        style: pw.TextStyle(
                          color: _gold,
                          fontSize: 5.5,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ],
                  ],
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  _formatInr(pick.pricePaidLakhs),
                  style: pw.TextStyle(
                    color: _gold,
                    fontSize: 7.5,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static Future<void> exportAllTeamsPdf(Room room) async {
    final photoMap = await _prefetchPhotos(room.teams);
    final doc = pw.Document();

    for (final team in room.teams) {
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4.landscape,
          margin: pw.EdgeInsets.zero,
          build: (_) => _buildTeamPage(team: team, room: room, photoMap: photoMap),
        ),
      );
    }

    final bytes = await doc.save();
    final dir = await getTemporaryDirectory();
    final code = _sanitize(room.code.toUpperCase(), 'ROOM');
    final file = File('${dir.path}/AuctionArena_AllTeams_$code.pdf');
    await file.writeAsBytes(bytes);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        subject: 'Auction Arena - All Teams Squads PDF ($code)',
      ),
    );
  }

  static Future<void> exportMyTeamPdf(RoomTeam team, Room room) async {
    final photoMap = await _prefetchPhotos([team]);
    final doc = pw.Document();

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: pw.EdgeInsets.zero,
        build: (_) => _buildTeamPage(team: team, room: room, photoMap: photoMap),
      ),
    );

    final bytes = await doc.save();
    final dir = await getTemporaryDirectory();
    final code = _sanitize(room.code.toUpperCase(), 'ROOM');
    final teamPart = _sanitize(team.teamName, 'MyTeam');
    final file = File('${dir.path}/AuctionArena_${teamPart}_$code.pdf');
    await file.writeAsBytes(bytes);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        subject: 'Auction Arena - ${team.teamName} Visual Squad PDF',
      ),
    );
  }
}
