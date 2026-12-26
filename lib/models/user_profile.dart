class UserProfile {
  final String id;
  final String displayName;
  final String teamName;
  final String avatarUrl;
  final DateTime? createdAt;

  UserProfile({
    required this.id,
    required this.displayName,
    required this.teamName,
    required this.avatarUrl,
    this.createdAt,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      displayName: json['display_name'] as String? ?? 'Manager',
      teamName: json['team_name'] as String? ?? 'My Team',
      avatarUrl: json['avatar_url'] as String? ?? '🦁',
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'display_name': displayName,
      'team_name': teamName,
      'avatar_url': avatarUrl,
    };
  }
}
