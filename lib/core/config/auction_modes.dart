class AuctionModeConfig {
  final String id;
  final String label;
  final String shortLabel;
  final String tag;
  final String icon;
  final String playerTable;
  final String playerFkColumn;
  final bool filterBySport;
  final int totalPlayers;
  final int maxTeams;
  final int defaultPurseLakhs;
  final int minPurseLakhs;
  final int maxPurseLakhs;
  final int defaultSquadLimit;
  final int minSquadLimit;
  final int maxSquadLimit;
  final List<int>? allowedSquadLimits;
  final int defaultMaxOverseas;
  final int minMaxOverseas;
  final int maxMaxOverseas;
  final List<int>? allowedMaxOverseas;
  final bool isEnabled;
  final bool legacyOnly;

  const AuctionModeConfig({
    required this.id,
    required this.label,
    required this.shortLabel,
    required this.tag,
    required this.icon,
    required this.playerTable,
    required this.playerFkColumn,
    required this.filterBySport,
    required this.totalPlayers,
    required this.maxTeams,
    required this.defaultPurseLakhs,
    required this.minPurseLakhs,
    required this.maxPurseLakhs,
    required this.defaultSquadLimit,
    required this.minSquadLimit,
    required this.maxSquadLimit,
    this.allowedSquadLimits,
    required this.defaultMaxOverseas,
    required this.minMaxOverseas,
    required this.maxMaxOverseas,
    this.allowedMaxOverseas,
    this.isEnabled = true,
    this.legacyOnly = false,
  });

  String get playerEmbed => 'player:$playerTable(*)';
  bool get isLegends => id == 'ipl_legends';
}

class AuctionModes {
  static const String apiBaseUrl = 'https://auctionarena-org.onrender.com';
  static const String productionShareOrigin = 'https://auctionarena.org';
  static const String donationSupportUrl = 'https://rzp.io/rzp/wPL9hBPr';

  static const AuctionModeConfig ipl = AuctionModeConfig(
    id: 'ipl',
    label: 'Indian Premier League',
    shortLabel: 'IPL',
    tag: 'IPL Cricket',
    icon: '🏏',
    playerTable: 'players',
    playerFkColumn: 'player_id',
    filterBySport: true,
    totalPlayers: 235,
    maxTeams: 10,
    defaultPurseLakhs: 12000,
    minPurseLakhs: 5000,
    maxPurseLakhs: 15000,
    defaultSquadLimit: 25,
    minSquadLimit: 10,
    maxSquadLimit: 30,
    defaultMaxOverseas: 8,
    minMaxOverseas: 4,
    maxMaxOverseas: 11,
    isEnabled: true,
  );

  static const AuctionModeConfig iplLegends = AuctionModeConfig(
    id: 'ipl_legends',
    label: 'Greatest IPL Players',
    shortLabel: 'IPL Legends',
    tag: 'IPL LEGENDS',
    icon: '🏆',
    playerTable: 'ipl_legends_players',
    playerFkColumn: 'legend_player_id',
    filterBySport: false,
    totalPlayers: 150,
    maxTeams: 8,
    defaultPurseLakhs: 12000,
    minPurseLakhs: 5000,
    maxPurseLakhs: 15000,
    defaultSquadLimit: 15,
    minSquadLimit: 12,
    maxSquadLimit: 16,
    allowedSquadLimits: [12, 13, 14, 15, 16],
    defaultMaxOverseas: 5,
    minMaxOverseas: 4,
    maxMaxOverseas: 6,
    allowedMaxOverseas: [4, 5, 6],
    isEnabled: true,
  );

  static const AuctionModeConfig football = AuctionModeConfig(
    id: 'football',
    label: 'World Football',
    shortLabel: 'Football',
    tag: 'World Football',
    icon: '⚽',
    playerTable: 'players',
    playerFkColumn: 'player_id',
    filterBySport: true,
    totalPlayers: 500,
    maxTeams: 10,
    defaultPurseLakhs: 12000,
    minPurseLakhs: 5000,
    maxPurseLakhs: 15000,
    defaultSquadLimit: 25,
    minSquadLimit: 10,
    maxSquadLimit: 30,
    defaultMaxOverseas: 8,
    minMaxOverseas: 4,
    maxMaxOverseas: 11,
    isEnabled: false,
  );

  static const AuctionModeConfig kabaddi = AuctionModeConfig(
    id: 'kabaddi',
    label: 'Legacy Room',
    shortLabel: 'Legacy',
    tag: 'Legacy',
    icon: '🏟️',
    playerTable: 'players',
    playerFkColumn: 'player_id',
    filterBySport: true,
    totalPlayers: 0,
    maxTeams: 10,
    defaultPurseLakhs: 400,
    minPurseLakhs: 100,
    maxPurseLakhs: 15000,
    defaultSquadLimit: 18,
    minSquadLimit: 10,
    maxSquadLimit: 30,
    defaultMaxOverseas: 8,
    minMaxOverseas: 0,
    maxMaxOverseas: 11,
    isEnabled: false,
    legacyOnly: true,
  );

  static const List<AuctionModeConfig> selectableModes = [
    ipl,
    iplLegends,
    football,
  ];

  static AuctionModeConfig getMode(String? sport) {
    switch (sport) {
      case 'ipl_legends':
        return iplLegends;
      case 'football':
        return football;
      case 'kabaddi':
        return kabaddi;
      case 'ipl':
      default:
        return ipl;
    }
  }

  static List<int> getAllowedIncrements(int currentBidLakhs) {
    if (currentBidLakhs < 0) return const [];
    if (currentBidLakhs < 500) return const [25];
    if (currentBidLakhs < 700) return const [25, 50];
    return const [25, 50, 100];
  }
}
