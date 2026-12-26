import 'squad_pick.dart';
import 'user_profile.dart';

class RoomTeam {
  final String id;
  final String roomId;
  final String? userId;
  final String teamName;
  int purseRemainingLakhs;
  int overseasCount;
  int squadCount;
  bool isReady;
  bool unsoldReady;
  final DateTime? joinedAt;
  final UserProfile? user;
  List<SquadPick> picks;

  RoomTeam({
    required this.id,
    required this.roomId,
    this.userId,
    required this.teamName,
    required this.purseRemainingLakhs,
    this.overseasCount = 0,
    this.squadCount = 0,
    this.isReady = false,
    this.unsoldReady = false,
    this.joinedAt,
    this.user,
    this.picks = const [],
  });

  factory RoomTeam.fromJson(Map<String, dynamic> json) {
    List<SquadPick> picksList = [];
    if (json['squad_picks'] != null && json['squad_picks'] is List) {
      picksList = (json['squad_picks'] as List)
          .map((p) => SquadPick.fromJson(p as Map<String, dynamic>))
          .toList();
    } else if (json['picks'] != null && json['picks'] is List) {
      picksList = (json['picks'] as List)
          .map((p) => SquadPick.fromJson(p as Map<String, dynamic>))
          .toList();
    }

    return RoomTeam(
      id: json['id'] as String,
      roomId: json['room_id'] as String,
      userId: json['user_id'] as String?,
      teamName: json['team_name'] as String? ?? 'Team',
      purseRemainingLakhs:
          (json['purse_remaining_lakhs'] as num?)?.toInt() ?? 12000,
      overseasCount: (json['overseas_count'] as num?)?.toInt() ?? 0,
      squadCount: (json['squad_count'] as num?)?.toInt() ?? 0,
      isReady: json['is_ready'] as bool? ?? false,
      unsoldReady: json['unsold_ready'] as bool? ?? false,
      joinedAt: json['joined_at'] != null
          ? DateTime.tryParse(json['joined_at'].toString())
          : null,
      user: json['user'] is Map
          ? UserProfile.fromJson(Map<String, dynamic>.from(json['user'] as Map))
          : null,
      picks: picksList,
    );
  }

  /// Parse socket lobby:teams payload — the backend uses snake_case with nested user object.
  /// This is identical to fromJson but kept separate for clarity.
  factory RoomTeam.fromSocketMap(Map<String, dynamic> json) {
    return RoomTeam.fromJson(json);
  }

  /// Build a lightweight RoomTeam from auction:sold winnerTeam payload.
  factory RoomTeam.fromSocketTeam(Map<String, dynamic> json) {
    return RoomTeam(
      id: json['id']?.toString() ?? '',
      roomId: json['room_id']?.toString() ?? '',
      userId: json['user_id']?.toString(),
      teamName: json['team_name']?.toString() ?? 'Team',
      purseRemainingLakhs: (json['purse_remaining_lakhs'] as num?)?.toInt() ?? 0,
      overseasCount: (json['overseas_count'] as num?)?.toInt() ?? 0,
      squadCount: (json['squad_count'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'room_id': roomId,
      'user_id': userId,
      'team_name': teamName,
      'purse_remaining_lakhs': purseRemainingLakhs,
      'overseas_count': overseasCount,
      'squad_count': squadCount,
      'is_ready': isReady,
      'unsold_ready': unsoldReady,
    };
  }
}
