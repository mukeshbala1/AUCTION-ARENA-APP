import '../core/config/auction_modes.dart';
import 'room_team.dart';
import 'user_profile.dart';

class Room {
  final String id;
  final String code;
  final String sport;
  final String? adminId;
  String status;
  final int squadLimit;
  final int purseLakhs;
  final int maxOverseas;
  final int? maxTeamsOverride;
  final String? modeLabelOverride;
  final String playerOrder;
  final String? roomName;
  final DateTime? createdAt;
  final UserProfile? admin;
  final List<RoomTeam> teams;

  Room({
    required this.id,
    required this.code,
    required this.sport,
    this.adminId,
    this.status = 'waiting',
    this.squadLimit = 25,
    this.purseLakhs = 12000,
    this.maxOverseas = 8,
    this.maxTeamsOverride,
    this.modeLabelOverride,
    this.playerOrder = 'shuffled',
    this.roomName,
    this.createdAt,
    this.admin,
    this.teams = const [],
  });

  AuctionModeConfig get modeConfig => AuctionModes.getMode(sport);
  int get maxTeams => maxTeamsOverride ?? modeConfig.maxTeams;
  String get modeLabel => modeLabelOverride ?? modeConfig.label;
  bool get isLegends => sport == 'ipl_legends';

  factory Room.fromJson(Map<String, dynamic> json) {
    List<RoomTeam> teamsList = [];
    if (json['room_teams'] != null && json['room_teams'] is List) {
      teamsList = (json['room_teams'] as List)
          .map((t) => RoomTeam.fromJson(t as Map<String, dynamic>))
          .toList();
    }

    return Room(
      id: json['id'] as String,
      code: json['code'] as String,
      sport: json['sport'] as String? ?? 'ipl',
      adminId: json['admin_id'] as String?,
      status: json['status'] as String? ?? 'waiting',
      squadLimit: (json['squad_limit'] as num?)?.toInt() ?? 25,
      purseLakhs: (json['purse_lakhs'] as num?)?.toInt() ?? 12000,
      maxOverseas: (json['max_overseas'] as num?)?.toInt() ?? 8,
      maxTeamsOverride: (json['max_teams'] as num?)?.toInt(),
      modeLabelOverride: json['mode_label'] as String?,
      playerOrder: json['player_order'] as String? ?? 'shuffled',
      roomName: json['room_name'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      admin: json['admin'] is Map
          ? UserProfile.fromJson(Map<String, dynamic>.from(json['admin'] as Map))
          : null,
      teams: teamsList,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'code': code,
      'sport': sport,
      'admin_id': adminId,
      'status': status,
      'squad_limit': squadLimit,
      'purse_lakhs': purseLakhs,
      'max_overseas': maxOverseas,
      'player_order': playerOrder,
      'room_name': roomName,
    };
  }
}
