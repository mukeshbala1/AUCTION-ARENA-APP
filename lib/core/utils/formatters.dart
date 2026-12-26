class Formatters {
  static String formatCurrency(int lakhs) {
    if (lakhs >= 100) {
      final cr = lakhs / 100.0;
      final str = cr.toStringAsFixed(2);
      if (str.endsWith('.00')) {
        return '₹${str.substring(0, str.length - 3)} Cr';
      } else if (str.endsWith('0')) {
        return '₹${str.substring(0, str.length - 1)} Cr';
      }
      return '₹$str Cr';
    }
    return '₹$lakhs L';
  }

  static String formatStyle(String? style) {
    if (style == null || style.isEmpty || style == 'none') return '';
    return style
        .split('_')
        .map((w) => w.isNotEmpty ? '${w[0].toUpperCase()}${w.substring(1)}' : '')
        .join(' ');
  }

  static String normalizeRole(String? role) {
    final raw = (role ?? '').toLowerCase();
    if (raw == 'wicket_keeper') return 'wicketkeeper';
    if (raw == 'all_rounder') return 'allrounder';
    return raw;
  }

  static String getRoleLabel(String? role) {
    final norm = normalizeRole(role);
    switch (norm) {
      case 'batsman':
        return 'Batsman';
      case 'bowler':
        return 'Bowler';
      case 'wicketkeeper':
        return 'Wicketkeeper';
      case 'allrounder':
        return 'All-Rounder';
      case 'raider':
        return 'Raider';
      case 'defender':
        return 'Defender';
      case 'st':
        return 'Striker';
      case 'lw':
        return 'Left Wing';
      case 'rw':
        return 'Right Wing';
      case 'cm':
        return 'Midfielder';
      case 'cdm':
        return 'Def. Mid';
      case 'cam':
        return 'Att. Mid';
      case 'cb':
        return 'Center Back';
      case 'lb':
        return 'Left Back';
      case 'rb':
        return 'Right Back';
      case 'gk':
        return 'Goalkeeper';
      default:
        return norm.toUpperCase();
    }
  }

  static String getRoleShortLabel(String? role) {
    final norm = normalizeRole(role);
    switch (norm) {
      case 'batsman':
        return 'BAT';
      case 'bowler':
        return 'BWL';
      case 'wicketkeeper':
        return 'WK';
      case 'allrounder':
        return 'AR';
      case 'raider':
        return 'RAID';
      case 'defender':
        return 'DEF';
      case 'st':
        return 'ST';
      case 'cm':
        return 'MID';
      case 'cb':
        return 'CB';
      case 'gk':
        return 'GK';
      default:
        return norm.length > 3 ? norm.substring(0, 3).toUpperCase() : norm.toUpperCase();
    }
  }
}
