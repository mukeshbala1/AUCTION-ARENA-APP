class Bid {
  final String id;
  final String lotId;
  final String teamId;
  final String? teamName;
  final int amountLakhs;
  final DateTime placedAt;

  Bid({
    required this.id,
    required this.lotId,
    required this.teamId,
    this.teamName,
    required this.amountLakhs,
    required this.placedAt,
  });

  factory Bid.fromJson(Map<String, dynamic> json) {
    return Bid(
      id: json['id'] as String? ?? '',
      lotId: json['lot_id'] as String? ?? '',
      teamId: json['team_id'] as String? ?? '',
      teamName: json['team_name'] as String?,
      amountLakhs: (json['amount_lakhs'] as num?)?.toInt() ?? 0,
      placedAt: json['placed_at'] != null
          ? DateTime.tryParse(json['placed_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'lot_id': lotId,
      'team_id': teamId,
      'amount_lakhs': amountLakhs,
    };
  }
}
