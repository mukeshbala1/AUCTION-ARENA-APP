class Player {
  final String id;
  final String sport;
  final String name;
  final String country;
  final bool isOverseas;
  final bool isCapped;
  final String role;
  final String? battingStyle;
  final String? bowlingStyle;
  final int basePriceLakhs;
  final String? previousTeam;
  final bool isActive;
  final Map<String, dynamic> statsLastIpl;
  final Map<String, dynamic> statsTotalIpl;
  final Map<String, dynamic> statsTotalT20;
  final String? photoUrl;

  Player({
    required this.id,
    required this.sport,
    required this.name,
    required this.country,
    required this.isOverseas,
    required this.isCapped,
    required this.role,
    this.battingStyle,
    this.bowlingStyle,
    required this.basePriceLakhs,
    this.previousTeam,
    this.isActive = true,
    this.statsLastIpl = const {},
    this.statsTotalIpl = const {},
    this.statsTotalT20 = const {},
    this.photoUrl,
  });

  factory Player.fromJson(Map<String, dynamic> json) {
    return Player(
      id: json['id'] as String,
      sport: json['sport'] as String? ?? 'ipl',
      name: json['name'] as String? ?? 'Player',
      country: json['country'] as String? ?? 'India',
      isOverseas: json['is_overseas'] as bool? ?? false,
      isCapped: json['is_capped'] as bool? ?? true,
      role: json['role'] as String? ?? 'batsman',
      battingStyle: json['batting_style'] as String?,
      bowlingStyle: json['bowling_style'] as String?,
      basePriceLakhs: (json['base_price_lakhs'] as num?)?.toInt() ?? 100,
      previousTeam: json['previous_team'] as String?,
      isActive: json['is_active'] as bool? ?? true,
      statsLastIpl: json['stats_last_ipl'] is Map
          ? Map<String, dynamic>.from(json['stats_last_ipl'] as Map)
          : {},
      statsTotalIpl: json['stats_total_ipl'] is Map
          ? Map<String, dynamic>.from(json['stats_total_ipl'] as Map)
          : {},
      statsTotalT20: json['stats_total_t20'] is Map
          ? Map<String, dynamic>.from(json['stats_total_t20'] as Map)
          : {},
      photoUrl: json['photo_url'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'sport': sport,
      'name': name,
      'country': country,
      'is_overseas': isOverseas,
      'is_capped': isCapped,
      'role': role,
      'batting_style': battingStyle,
      'bowling_style': bowlingStyle,
      'base_price_lakhs': basePriceLakhs,
      'previous_team': previousTeam,
      'is_active': isActive,
      'photo_url': photoUrl,
    };
  }
}
