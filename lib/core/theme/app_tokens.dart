/// Design tokens on a 4px base grid for spacing, radii, tap targets, and motion.
class AppSpacing {
  static const double xxs = 2.0;
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 20.0;
  static const double xxl = 24.0;
  static const double xxxl = 32.0;

  // Layout semantic tokens
  static const double screenHorizontal = xl; // 20px
  static const double cardGap = md; // 12px
  static const double cardPadding = lg; // 16px
  static const double sectionGap = md; // 12px
  static const double minTapTarget = 44.0;
  static const double chipHeight = 36.0;
  static const double categoryDotSize = 4.0;
}

class AppRadius {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0; // inner elements
  static const double lg = 16.0; // cards
  static const double card = 16.0;
  static const double inner = 12.0;
  static const double xl = 20.0;
  static const double pill = 999.0; // chips and pills
}

class AppDurations {
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 220);
  static const Duration slow = Duration(milliseconds: 350);
}
