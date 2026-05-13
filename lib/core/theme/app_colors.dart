import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // ── Primary Palette ──
  static const Color primaryIndigo = Color(0xFF6C63FF);
  static const Color primaryIndigoLight = Color(0xFF8B83FF);
  static const Color primaryIndigoDark = Color(0xFF4A42E0);

  // ── Accent Colors ──
  static const Color accentEmerald = Color(0xFF00D09C);
  static const Color accentCoral = Color(0xFFFF6B6B);
  static const Color accentAmber = Color(0xFFFFB74D);
  static const Color accentCyan = Color(0xFF26C6DA);

  // ── Dark Theme ──
  static const Color darkBg = Color(0xFF0A0E27);
  static const Color darkSurface = Color(0xFF141834);
  static const Color darkCard = Color(0xFF1C2044);
  static const Color darkCardLight = Color(0xFF252A54);
  static const Color darkBorder = Color(0xFF2A2F5A);

  // ── Light Theme ──
  static const Color lightBg = Color(0xFFF5F6FA);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightCardLight = Color(0xFFF0F1F5);
  static const Color lightBorder = Color(0xFFE2E4EA);

  // ── Text Colors ──
  static const Color textWhite = Color(0xFFF0F0F5);
  static const Color textGrey = Color(0xFF8E92BC);
  static const Color textDarkGrey = Color(0xFF5A5E82);
  static const Color textDark = Color(0xFF1A1D3E);
  static const Color textMedium = Color(0xFF4A4D6E);

  // ── Semantic ──
  static const Color income = Color(0xFF00D09C);
  static const Color expense = Color(0xFFFF6B6B);
  static const Color warning = Color(0xFFFFB74D);
  static const Color info = Color(0xFF26C6DA);

  // ── Gradients ──
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF6C63FF), Color(0xFF8B83FF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient incomeGradient = LinearGradient(
    colors: [Color(0xFF00D09C), Color(0xFF00E6AC)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient expenseGradient = LinearGradient(
    colors: [Color(0xFFFF6B6B), Color(0xFFFF8A80)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient darkCardGradient = LinearGradient(
    colors: [Color(0xFF1C2044), Color(0xFF252A54)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient balanceCardGradient = LinearGradient(
    colors: [Color(0xFF6C63FF), Color(0xFF4A42E0), Color(0xFF3D35C9)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // ── Category Colors ──
  static const List<Color> categoryColors = [
    Color(0xFFFF6B6B), // Food
    Color(0xFF26C6DA), // Transport
    Color(0xFFFFB74D), // Shopping
    Color(0xFF7C4DFF), // Bills
    Color(0xFF00D09C), // Health
    Color(0xFFFF7043), // Entertainment
    Color(0xFF42A5F5), // Education
    Color(0xFFAB47BC), // Travel
    Color(0xFF66BB6A), // Groceries
    Color(0xFF8E92BC), // Other
    Color(0xFF00D09C), // Salary
    Color(0xFF26C6DA), // Freelance
    Color(0xFFFFB74D), // Investment
    Color(0xFFFF7043), // Gift
    Color(0xFF42A5F5), // Refund
    Color(0xFF8E92BC), // Other Income
  ];
}
