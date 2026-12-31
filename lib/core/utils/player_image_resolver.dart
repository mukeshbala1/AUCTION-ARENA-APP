import '../config/auction_modes.dart';
import '../../models/player.dart';

class PhotoAttribution {
  final String? id;
  final String nameKey;
  final String playerName;
  final String creator;
  final String sourceLabel;
  final String sourceUrl;
  final String licenseLabel;
  final String licenseUrl;
  final String modifications;

  const PhotoAttribution({
    this.id,
    required this.nameKey,
    required this.playerName,
    required this.creator,
    required this.sourceLabel,
    required this.sourceUrl,
    required this.licenseLabel,
    required this.licenseUrl,
    required this.modifications,
  });
}

/// Centralized player image resolver mirroring frontend/src/lib/playerImageResolver.js.
/// Uses ID-keyed overrides, DuckDuckGo wrapped inner URL extraction, and Render
/// backend `/api/image-proxy` fallback for flaky/no-CORS hosts.
class PlayerImageResolver {
  static const int minValidImagePx = 40;

  static const Map<String, String> verifiedPlayerPhotoOverrides = {
    '932570f5-c7ef-4d94-a8ce-1a352063408a':
        'https://upload.wikimedia.org/wikipedia/commons/e/eb/Shivam_Dube.jpg',
  };

  static const Map<String, String> _verifiedNameRolePhotoOverrides = {
    'shivam dube::ALL':
        'https://upload.wikimedia.org/wikipedia/commons/e/eb/Shivam_Dube.jpg',
  };

  static const List<PhotoAttribution> photoAttributions = [
    PhotoAttribution(
      id: '932570f5-c7ef-4d94-a8ce-1a352063408a',
      nameKey: 'shivam dube',
      playerName: 'Shivam Dube',
      creator: 'Dee03',
      sourceLabel: 'Wikimedia Commons',
      sourceUrl: 'https://commons.wikimedia.org/wiki/File:Shivam_Dube.jpg',
      licenseLabel: 'CC BY-SA 4.0',
      licenseUrl: 'https://creativecommons.org/licenses/by-sa/4.0/',
      modifications: 'cropped and resized to fit card frame',
    ),
    PhotoAttribution(
      nameKey: 'shane warne',
      playerName: 'Shane Warne',
      creator: 'Tourism Victoria from Australia',
      sourceLabel: 'Wikimedia Commons',
      sourceUrl: 'https://commons.wikimedia.org/wiki/File:Shane_Warne_February_2015.jpg',
      licenseLabel: 'CC BY 2.0',
      licenseUrl: 'https://creativecommons.org/licenses/by/2.0/',
      modifications: 'cropped and resized to fit card frame',
    ),
    PhotoAttribution(
      nameKey: 'jacques kallis',
      playerName: 'Jacques Kallis',
      creator: 'Kolkata Knight Riders - Official',
      sourceLabel: 'Wikimedia Commons',
      sourceUrl: 'https://commons.wikimedia.org/wiki/File:Jacques_Kallis_1.jpg',
      licenseLabel: 'CC BY 3.0',
      licenseUrl: 'https://creativecommons.org/licenses/by/3.0/',
      modifications: 'cropped and resized to fit card frame',
    ),
  ];

  static const Set<String> _knownNoCorsHosts = {
    'assets.thehansindia.com',
    'c.ndtvimg.com',
    'img.ipl.com',
    'img.playerswiki.com',
    'kheltoday.com',
    'm.economictimes.com',
    'resize.indiatv.in',
    'sportsmatik.com',
    'static-files.cricket-australia.pulselive.com',
    'static.cricbuzz.com',
    'studybizz.com',
    'www.crictotal.com',
    'www.gujarattitansipl.com',
    'www.lucknowsupergiants.in',
    'www.panthalassanews.com',
    'www.rajasthanroyals.com',
  };

  static const Set<String> _knownFlakyDirectHosts = {
    'c.ndtvimg.com',
    'documents.bcci.tv',
    'static.cricbuzz.com',
    'www.gujarattitansipl.com',
    'www.lucknowsupergiants.in',
    'www.rajasthanroyals.com',
  };

  static final List<RegExp> _placeholderPatterns = [
    RegExp(r'/placeholder([._/-]|$)', caseSensitive: false),
    RegExp(r'/default[-_]?(player|avatar|profile|user|image)([._/-]|$)',
        caseSensitive: false),
    RegExp(r'/no[-_]?(photo|image|avatar)([._/-]|$)', caseSensitive: false),
    RegExp(r'/missing[-_]?(photo|image|player)([._/-]|$)', caseSensitive: false),
    RegExp(r'/favicon\.(ico|png)$', caseSensitive: false),
    RegExp(r'/generic[-_]?silhouette', caseSensitive: false),
    RegExp(r'/site[-_]?logo\.', caseSensitive: false),
  ];

  static String normalizeRoleCode(String? role) {
    final raw = (role ?? '')
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[\s_-]'), '');
    if (raw == 'batsman' || raw == 'bat' || raw == 'batter') return 'BAT';
    if (raw == 'bowler' || raw == 'bowl') return 'BOWL';
    if (raw == 'allrounder' || raw == 'all' || raw == 'ar') return 'ALL';
    if (raw == 'wicketkeeper' || raw == 'wk' || raw == 'keeper') return 'WK';
    return raw.isNotEmpty
        ? raw.substring(0, raw.length < 4 ? raw.length : 4).toUpperCase()
        : 'PLR';
  }

  static String normalizeNameKey(String? name) {
    return (name ?? '')
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static bool isPlaceholderOrLogoUrl(String? url) {
    final val = (url ?? '').trim();
    if (val.isEmpty) return true;
    return _placeholderPatterns.any((re) => re.hasMatch(val));
  }

  static String cleanImageUrl(String? rawUrl) {
    final raw = (rawUrl ?? '').trim().replaceAll(RegExp(r'\$0$'), '');
    if (raw.isEmpty) return '';
    try {
      final parsed = Uri.parse(raw);
      if (parsed.scheme != 'https' && parsed.scheme != 'http') return '';
      if (parsed.userInfo.isNotEmpty) return '';
      if (isPlaceholderOrLogoUrl(parsed.path)) return '';
      return parsed.toString();
    } catch (_) {
      return '';
    }
  }

  static String buildProxyImageUrl(
    String targetUrl, {
    String apiBaseUrl = AuctionModes.apiBaseUrl,
  }) {
    final cleanTarget = cleanImageUrl(targetUrl);
    final base = apiBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (cleanTarget.isEmpty || base.isEmpty) return '';
    if (!cleanTarget.startsWith('https://')) return '';
    return '$base/api/image-proxy?url=${Uri.encodeQueryComponent(cleanTarget)}';
  }

  static String resolvePlayerPhoto(Player? player, {String? overrideUrl}) {
    if (player == null) return cleanImageUrl(overrideUrl);
    final idKey = player.id;
    if (verifiedPlayerPhotoOverrides.containsKey(idKey)) {
      return verifiedPlayerPhotoOverrides[idKey]!;
    }
    final nameKey = normalizeNameKey(player.name);
    final roleCode = normalizeRoleCode(player.role);
    final nrKey = nameKey.isNotEmpty ? '$nameKey::$roleCode' : '';
    if (nrKey.isNotEmpty && _verifiedNameRolePhotoOverrides.containsKey(nrKey)) {
      return _verifiedNameRolePhotoOverrides[nrKey]!;
    }
    return cleanImageUrl(overrideUrl ?? player.photoUrl);
  }

  static List<String> getCandidateUrls(
    String? rawUrl, {
    bool forPdf = false,
    String apiBaseUrl = AuctionModes.apiBaseUrl,
  }) {
    final primary = cleanImageUrl(rawUrl);
    if (primary.isEmpty) return const [];

    String innerUrl = '';
    String primaryHost = '';
    String innerHost = '';

    try {
      final parsed = Uri.parse(primary);
      primaryHost = parsed.host.toLowerCase();
      if (primaryHost.contains('duckduckgo.com')) {
        final wrapped = parsed.queryParameters['u'];
        if (wrapped != null && wrapped.isNotEmpty) {
          final inner = cleanImageUrl(wrapped);
          if (inner.isNotEmpty && inner != primary) {
            innerUrl = inner;
            innerHost = Uri.parse(inner).host.toLowerCase();
          }
        }
      }
    } catch (_) {}

    final candidates = <String>[];
    void add(String url) {
      if (url.isNotEmpty && !candidates.contains(url)) candidates.add(url);
    }

    final proxyRaw = buildProxyImageUrl(primary, apiBaseUrl: apiBaseUrl);
    final proxyInner = innerUrl.isNotEmpty
        ? buildProxyImageUrl(innerUrl, apiBaseUrl: apiBaseUrl)
        : '';

    if (forPdf) {
      if (innerUrl.isNotEmpty) {
        final risky = _knownNoCorsHosts.contains(innerHost) ||
            _knownFlakyDirectHosts.contains(innerHost);
        if (!risky && innerUrl.startsWith('https://')) {
          add(innerUrl);
          add(proxyRaw);
          add(proxyInner);
        } else {
          add(proxyRaw);
          add(proxyInner);
          add(innerUrl);
        }
      } else {
        final risky = _knownNoCorsHosts.contains(primaryHost) ||
            _knownFlakyDirectHosts.contains(primaryHost);
        if (risky) {
          add(proxyRaw);
          add(primary);
        } else {
          add(primary);
          add(proxyRaw);
        }
      }
      return candidates;
    }

    if (innerUrl.isNotEmpty) {
      add(primary);
      if (!_knownFlakyDirectHosts.contains(innerHost)) {
        add(innerUrl);
      }
      add(proxyRaw);
      add(proxyInner);
      if (_knownFlakyDirectHosts.contains(innerHost)) {
        add(innerUrl);
      }
    } else if (_knownFlakyDirectHosts.contains(primaryHost)) {
      add(proxyRaw);
      add(primary);
    } else {
      add(primary);
      add(proxyRaw);
    }

    return candidates;
  }

  static List<PhotoAttribution> getAttributionsForPlayers(List<Player> players) {
    final matched = <PhotoAttribution>[];
    final seen = <String>{};
    for (final p in players) {
      final nKey = normalizeNameKey(p.name);
      for (final attr in photoAttributions) {
        if (seen.contains(attr.sourceUrl)) continue;
        if ((attr.id != null && attr.id == p.id) ||
            (nKey.isNotEmpty && attr.nameKey == nKey)) {
          seen.add(attr.sourceUrl);
          matched.add(attr);
        }
      }
    }
    return matched;
  }
}
