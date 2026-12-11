import 'package:flutter/material.dart';

/// Kingside design tokens. Every colour, space and radius in the UI comes from here.
abstract final class KColors {
  // Brand: one restrained champagne gold. "emerald" is the success green, kept
  // under its old name so existing code keeps working.
  static const gold = Color(0xFFC9A66B);
  static const goldLight = Color(0xFFE3CB9F);
  static const goldDeep = Color(0xFFA2804A);

  /// Gold for text and icons on light backgrounds.
  static const goldInk = Color(0xFF8A6A38);

  /// Text and icons drawn on gold.
  static const onGold = Color(0xFF1C160D);

  /// Metallic fill for the hero cards (light top-left to deep bottom-right).
  static const goldGradient = [Color(0xFFE6D2A8), Color(0xFFCCAA72), Color(0xFFA9864F)];

  static const emerald = Color(0xFF5DAE87);
  static const emeraldDeep = Color(0xFF3F8C68);
  static const emeraldSoft = Color(0xFFA5D6BD);

  // Dark surfaces: warm near-black.
  static const graphite = Color(0xFF0C0D0F);
  static const charcoal = Color(0xFF15171A);
  static const charcoalRaised = Color(0xFF1D2024);
  static const charcoalBorder = Color(0xFF26292E);

  // Light surfaces: warm paper.
  static const paper = Color(0xFFF6F3EE);
  static const paperRaised = Color(0xFFFFFFFF);
  static const paperSunken = Color(0xFFEDE8E0);
  static const paperBorder = Color(0xFFE2DBD0);

  // Text
  static const inkDark = Color(0xFF17150F);
  static const inkMutedDark = Color(0xFF6B675F);
  static const inkLight = Color(0xFFEEEAE3);
  static const inkMutedLight = Color(0xFF8F9094);

  // Feedback (muted, so they sit well next to the gold)
  static const success = emerald;
  static const danger = Color(0xFFD7675C);
  static const warning = Color(0xFFD9A35B);

  /// Streak flame.
  static const fire = Color(0xFFDE7B4A);
}

abstract final class KSpace {
  static const xxs = 2.0;
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const xxxl = 48.0;
}

abstract final class KRadius {
  static const sm = 6.0;
  static const md = 10.0;
  static const lg = 14.0;
  static const xl = 20.0;
  static const pill = 999.0;
}

abstract final class KMotion {
  static const fast = Duration(milliseconds: 120);
  static const medium = Duration(milliseconds: 200);
  static const slow = Duration(milliseconds: 320);
  static const curve = Curves.easeOutCubic;
}
