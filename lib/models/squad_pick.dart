import 'player.dart';

class SquadPick {
  final String id;
  final String roomId;
  final String teamId;
  final String? playerId;
  final String? legendPlayerId;
  final String? lotId;
  final int pricePaidLakhs;
  final DateTime? pickedAt;
  final Player? player;

  SquadPick({
    required this.id,
    required this.roomId,
    required this.teamId,
    this.playerId,
    this.legendPlayerId,
    this.lotId,
    required this.pricePaidLakhs,
    this.pickedAt,
    this.player,
  });

  int get amountLakhs => pricePaidLakhs;
  String get effectivePlayerId => playerId ?? legendPlayerId ?? player?.id ?? '';

  factory SquadPick.fromJson(Map<String, dynamic> json) {
    return SquadPick(
      id: json['id'] as String,
      roomId: json['room_id'] as String,
      teamId: json['team_id'] as String,
      playerId: json['player_id'] as String?,
      legendPlayerId: json['legend_player_id'] as String?,
      lotId: json['lot_id'] as String?,
      pricePaidLakhs: (json['price_paid_lakhs'] as num?)?.toInt() ?? 0,
      pickedAt: json['picked_at'] != null
          ? DateTime.tryParse(json['picked_at'].toString())
          : null,
      player: json['player'] is Map
          ? Player.fromJson(Map<String, dynamic>.from(json['player'] as Map))
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'room_id': roomId,
      'team_id': teamId,
      'player_id': playerId,
      'legend_player_id': legendPlayerId,
      'lot_id': lotId,
      'price_paid_lakhs': pricePaidLakhs,
    };
  }
}
