import 'package:flutter/material.dart';

class AppColors {
  // Backgrounds
  static const Color background = Color(0xFF07070E);
  static const Color surface = Color(0xFF131321);
  static const Color surfaceLight = Color(0xFF1A1A2E);
  static const Color surfaceCard = Color(0xFF161626);

  // Accents
  static const Color gold = Color(0xFFF2A623);
  static const Color goldDark = Color(0xFFBA7517);
  static const Color goldGlow = Color(0x33F2A623);
  
  static const Color coral = Color(0xFFD85A30);
  static const Color coralLight = Color(0xFFF07050);
  
  static const Color green = Color(0xFF4CAF7D);
  static const Color greenLight = Color(0xFF6DCFA0);

  static const Color blue = Color(0xFF6495ED);
  static const Color blueLight = Color(0xFF8ABCE8);

  static const Color purple = Color(0xFFB57CF5);
  static const Color purpleLight = Color(0xFFC99EF5);

  static const Color red = Color(0xFFE24B4A);

  // Text
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFB8B6AE);
  static const Color textMuted = Color(0xFF7A7870);

  // Borders & Dividers
  static const Color border = Color(0x14FFFFFF);
  static const Color borderLight = Color(0x24FFFFFF);
  static const Color borderGold = Color(0x4DF2A623);

  // Team Colors
  static const List<Color> teamColors = [
    Color(0xFFF2A623),
    Color(0xFFD85A30),
    Color(0xFF4CAF7D),
    Color(0xFF6495ED),
    Color(0xFFB57CF5),
    Color(0xFF4ECDC4),
    Color(0xFFFF6B6B),
    Color(0xFFFFE66D),
    Color(0xFFA8DADC),
    Color(0xFFF72585),
  ];

  static Color getTeamColor(int index) {
    return teamColors[index % teamColors.length];
  }

  // Role Colors
  static Color getRoleColor(String? role) {
    final r = (role ?? '').toLowerCase();
    switch (r) {
      case 'batsman':
      case 'defender':
      case 'cb':
      case 'lb':
      case 'rb':
        return blueLight;
      case 'bowler':
      case 'st':
      case 'lw':
      case 'rw':
        return gold;
      case 'allrounder':
      case 'all_rounder':
      case 'cm':
      case 'cdm':
      case 'cam':
        return greenLight;
      case 'wicketkeeper':
      case 'wicket_keeper':
      case 'raider':
        return coralLight;
      case 'gk':
        return purpleLight;
      default:
        return gold;
    }
  }

  static String getCountryFlag(String? country) {
    final flags = {
      'India': '🇮🇳',
      'Australia': '🇦🇺',
      'England': '🏴󠁧󠁢󠁥󠁮󠁧󠁿',
      'South Africa': '🇿🇦',
      'New Zealand': '🇳🇿',
      'West Indies': '🇯🇲',
      'Sri Lanka': '🇱🇰',
      'Afghanistan': '🇦🇫',
      'France': '🇫🇷',
      'Norway': '🇳🇴',
      'Netherlands': '🇳🇱',
      'Spain': '🇪🇸',
      'Brazil': '🇧🇷',
      'Iran': '🇮🇷',
      'Bangladesh': '🇧🇩',
      'Pakistan': '🇵🇰',
      'Argentina': '🇦🇷',
      'Portugal': '🇵🇹',
      'Germany': '🇩🇪',
    };
    return flags[country ?? ''] ?? '🌍';
  }
}
