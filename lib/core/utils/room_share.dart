import '../config/auction_modes.dart';

/// Room sharing & direct invite link helpers mirroring frontend/src/lib/roomShare.js.
class RoomShareHelper {
  static final RegExp _roomCodePattern = RegExp(r'^[A-Z0-9]{6}$');
  static final RegExp _invalidChars = RegExp(r'[^A-Z0-9\s-]');

  static String sanitizeRoomCode(String? rawCode) {
    final input = (rawCode ?? '').trim().toUpperCase();
    if (input.isEmpty || _invalidChars.hasMatch(input)) return '';
    final cleaned = input.replaceAll(RegExp(r'[\s-]'), '');
    return _roomCodePattern.hasMatch(cleaned) ? cleaned : '';
  }

  static String buildInviteUrl(
    String rawCode, {
    String origin = AuctionModes.productionShareOrigin,
  }) {
    final code = sanitizeRoomCode(rawCode);
    if (code.isEmpty) return '$origin/join';
    return '$origin/join?code=${Uri.encodeQueryComponent(code)}';
  }

  static ({String emoji, String phrase, String label}) getSportDetails(String? sport) {
    switch (sport) {
      case 'ipl_legends':
        return (
          emoji: '🏆',
          phrase: 'live Greatest IPL Players auction',
          label: 'Greatest IPL Players',
        );
      case 'football':
        return (
          emoji: '⚽',
          phrase: 'live football auction',
          label: 'World Football',
        );
      case 'kabaddi':
        return (
          emoji: '🏟️',
          phrase: 'live auction room',
          label: 'Auction Room',
        );
      case 'ipl':
      default:
        return (
          emoji: '🏏',
          phrase: 'live cricket auction',
          label: 'Indian Premier League',
        );
    }
  }

  static String buildInviteMessage({
    required String roomCode,
    required String? sport,
    String? roomName,
    String? inviteUrl,
    bool whatsappFormat = false,
  }) {
    final code = sanitizeRoomCode(roomCode);
    final url = inviteUrl ?? buildInviteUrl(code);
    final details = getSportDetails(sport);
    final cleanName = (roomName ?? '').trim();
    final truncated =
        cleanName.length > 60 ? cleanName.substring(0, 60) : cleanName;
    String bold(String text) => whatsappFormat ? '*$text*' : text;
    final roomLine =
        truncated.isNotEmpty ? '\n${bold('Room:')} $truncated\n' : '';

    return "${details.emoji} ${bold("You're invited to Auction Arena!")}\n\n"
        "Join my ${details.phrase}, bid for your favourite players and build your dream team!$roomLine\n"
        "🔑 ${bold('Room Code:')} $code\n\n"
        "🔗 ${bold('Join Now:')} $url\n\n"
        "Don't miss the action! 🔥";
  }

  static String buildEmailSubject(String roomCode) {
    final code = sanitizeRoomCode(roomCode);
    return 'Join my Auction Arena room ($code)';
  }
}
