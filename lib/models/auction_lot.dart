import 'player.dart';

class AuctionLot {
  final String id;
  final String roomId;
  final String? playerId;
  final String? legendPlayerId;
  final int lotNumber;
  String status;
  final int basePriceLakhs;
  int? finalPriceLakhs;
  String? winnerTeamId;
  DateTime? startedAt;
  DateTime? soldAt;
  bool isUnsoldRound;
  Player? player;

  AuctionLot({
    required this.id,
    required this.roomId,
    this.playerId,
    this.legendPlayerId,
    required this.lotNumber,
    this.status = 'pending',
    required this.basePriceLakhs,
    this.finalPriceLakhs,
    this.winnerTeamId,
    this.startedAt,
    this.soldAt,
    this.isUnsoldRound = false,
    this.player,
  });

  String? get effectivePlayerId => playerId ?? legendPlayerId ?? player?.id;

  factory AuctionLot.fromJson(Map<String, dynamic> json) {
    return AuctionLot(
      id: json['id'] as String,
      roomId: json['room_id'] as String,
      playerId: json['player_id'] as String?,
      legendPlayerId: json['legend_player_id'] as String?,
      lotNumber: (json['lot_number'] as num?)?.toInt() ?? 0,
      status: json['status'] as String? ?? 'pending',
      basePriceLakhs: (json['base_price_lakhs'] as num?)?.toInt() ?? 100,
      finalPriceLakhs: (json['final_price_lakhs'] as num?)?.toInt(),
      winnerTeamId: json['winner_team_id'] as String?,
      startedAt: json['started_at'] != null
          ? DateTime.tryParse(json['started_at'].toString())
          : null,
      soldAt: json['sold_at'] != null
          ? DateTime.tryParse(json['sold_at'].toString())
          : null,
      isUnsoldRound: json['is_unsold_round'] as bool? ?? false,
      player: json['player'] is Map
          ? Player.fromJson(Map<String, dynamic>.from(json['player'] as Map))
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'room_id': roomId,
      'player_id': playerId,
      'legend_player_id': legendPlayerId,
      'lot_number': lotNumber,
      'status': status,
      'base_price_lakhs': basePriceLakhs,
      'final_price_lakhs': finalPriceLakhs,
      'winner_team_id': winnerTeamId,
      'is_unsold_round': isUnsoldRound,
    };
  }
}
