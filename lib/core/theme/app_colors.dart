import 'package:flutter/material.dart';

/// Muted category accents used strictly as 4px dots or thin left edges.
enum AppCategory {
  work('Work', Color(0xFF7C8CFF)),
  health('Health', Color(0xFF5EC29A)),
  learning('Learning', Color(0xFFE0A96D)),
  meals('Meals', Color(0xFFD98A6C)),
  sleep('Sleep', Color(0xFF9B8CE8)),
  personal('Personal', Color(0xFF73B3D9));

  final String label;
  final Color color;
  const AppCategory(this.label, this.color);

  static AppCategory fromString(String? raw) {
    switch (raw?.toLowerCase().trim()) {
      case 'work':
      case 'deep work':
      case 'career':
      case 'coding & ai':
      case 'tech':
        return AppCategory.work;
      case 'health':
      case 'fitness':
      case 'water':
      case 'workout':
        return AppCategory.health;
      case 'learning':
      case 'study':
      case 'ai/ml':
        return AppCategory.learning;
      case 'meals':
      case 'diet':
      case 'nutrition':
        return AppCategory.meals;
      case 'sleep':
      case 'rest':
      case 'night':
        return AppCategory.sleep;
      default:
        return AppCategory.personal;
    }
  }
}

/// Calm, high-contrast dark-first color tokens for LifeOS.
class AppColors {
  // Primary Accent (soft indigo, used sparingly for primary actions & selected states)
  static const Color primary = Color(0xFF7C8CFF);
  static const Color primaryLight = Color(0xFF9AA7FF);
  static const Color primaryDark = Color(0xFF5E6EE6);
  static const Color primaryMuted = Color(0x247C8CFF); // ~14% opacity

  static const Color secondary = Color(0xFF73B3D9);
  static const Color secondaryLight = Color(0xFF93C7E6);
  static const Color secondaryMuted = Color(0x2473B3D9);

  static const Color accent = Color(0xFF5EC29A);

  // Semantic Status Colors (foreground + low-opacity background)
  static const Color success = Color(0xFF4ADE80);
  static const Color successMuted = Color(0x1F4ADE80);

  static const Color warning = Color(0xFFFBBF24);
  static const Color warningMuted = Color(0x1FFBBF24);

  static const Color danger = Color(0xFFF87171);
  static const Color dangerMuted = Color(0x1FF87171);
  static const Color urgent = danger;
  static const Color urgentMuted = dangerMuted;
  static const Color softDanger = Color(0xFFE07A7A);

  static const Color error = danger;
  static const Color info = secondary;

  // Priority Tokens (muted)
  static const Color high = Color(0xFFF59E0B);
  static const Color medium = Color(0xFF7C8CFF);
  static const Color low = Color(0xFF6B7180);
  static const Color highPriority = high;
  static const Color mediumPriority = medium;
  static const Color lowPriority = low;

  // Focus & Timer
  static const Color pomodoro = primary;
  static const Color shortBreak = accent;
  static const Color longBreak = secondary;

  // Calm Near-Black Dark Palette
  static const Color darkBackground = Color(0xFF0E0F13);
  static const Color darkSurface = Color(0xFF16181F);
  static const Color darkCard = Color(0xFF16181F);
  static const Color darkCardElevated = Color(0xFF1E212B);
  static const Color darkBorder = Color(0xFF2A2E3A);
  static const Color darkBorderSubtle = Color(0xFF20242E);
  static const Color darkTextPrimary = Color(0xFFF2F3F5);
  static const Color darkTextSecondary = Color(0xFF9AA0AE);
  static const Color darkTextTertiary = Color(0xFF6B7180);
  static const Color darkTextMuted = darkTextTertiary;

  // Legacy aliases retained so untouched screens compile cleanly
  static const Color cosmicBgTop = darkSurface;
  static const Color cosmicIndigo = primary;
  static const Color cosmicIndigoGlow = primaryLight;

  // Light Theme Palette (retained for theme_provider compatibility)
  static const Color lightBackground = Color(0xFFFAFAFA);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightCardElevated = Color(0xFFF4F4F5);
  static const Color lightBorder = Color(0xFFE4E4E7);
  static const Color lightBorderSubtle = Color(0xFFF4F4F5);
  static const Color lightTextPrimary = Color(0xFF09090B);
  static const Color lightTextSecondary = Color(0xFF52525B);
  static const Color lightTextMuted = Color(0xFFA1A1AA);
}
