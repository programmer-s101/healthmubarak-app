import 'package:flutter/material.dart';

// ─── Colour Palette ────────────────────────────────────────────────────────
class AppColors {
  AppColors._();

  // Primary – Deep Forest Green
  static const Color primary          = Color(0xFF2D7A4F);
  static const Color primaryLight     = Color(0xFF4CAF72);
  static const Color primaryDark      = Color(0xFF1A5C38);
  static const Color primaryContainer = Color(0xFFD4EFDF);

  // Secondary – Warm Amber
  static const Color secondary          = Color(0xFFF5A623);
  static const Color secondaryLight     = Color(0xFFFFBF4D);
  static const Color secondaryDark      = Color(0xFFD4881C);
  static const Color secondaryContainer = Color(0xFFFFF3E0);

  // Backgrounds
  static const Color background     = Color(0xFFF5F7F5);
  static const Color surface        = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFF0F4F0);
  static const Color cardBackground = Color(0xFFFFFFFF);

  // Text
  static const Color textPrimary   = Color(0xFF1A2E1F);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textHint      = Color(0xFF9CA3AF);
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  // Status
  static const Color success  = Color(0xFF27AE60);
  static const Color error    = Color(0xFFD93025);
  static const Color warning  = Color(0xFFF39C12);
  static const Color info     = Color(0xFF2980B9);

  // Border & Divider
  static const Color border   = Color(0xFFE5E7EB);
  static const Color divider  = Color(0xFFF3F4F6);

  // Status Badges
  static const Color badgePending  = Color(0xFFFFF3E0);
  static const Color badgePendingText = Color(0xFFD4881C);
  static const Color badgeClear    = Color(0xFFD4EFDF);
  static const Color badgeClearText = Color(0xFF1A5C38);

  // Shimmer
  static const Color shimmerBase      = Color(0xFFE8F5E9);
  static const Color shimmerHighlight = Color(0xFFF1F8F2);

  // Drawer
  static const Color drawerBackground = Color(0xFF1A2E1F);
  static const Color drawerActive     = Color(0xFF2D7A4F);
  static const Color drawerText       = Color(0xFFFFFFFF);
  static const Color drawerTextMuted  = Color(0xFF9CA3AF);
}
