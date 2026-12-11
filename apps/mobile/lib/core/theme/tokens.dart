import 'package:flutter/material.dart';

/// Kingside design tokens. Every colour, space and radius in the UI comes from here.
abstract final class KColors {
  // Brand
  static const emerald = Color(0xFF10B981);
  static const emeraldDeep = Color(0xFF0B8F63);
  static const emeraldSoft = Color(0xFF6EE7B7);
  static const gold = Color(0xFFD4A84B);
  static const goldLight = Color(0xFFF4D58D);
  static const goldDeep = Color(0xFFC08E3A);

  // Dark surfaces (graphite → charcoal)
  static const graphite = Color(0xFF0E1116);
  static const charcoal = Color(0xFF181C23);
  static const charcoalRaised = Color(0xFF20252E);
  static const charcoalBorder = Color(0xFF2A303A);

  // Light surfaces (warm neutrals)
  static const paper = Color(0xFFF7F5F1);
  static const paperRaised = Color(0xFFFFFFFF);
  static const paperSunken = Color(0xFFEDEAE4);
  static const paperBorder = Color(0xFFDDD8CF);

  // Text
  static const inkDark = Color(0xFF16181A);
  static const inkMutedDark = Color(0xFF5E6369);
  static const inkLight = Color(0xFFF2F2F0);
  static const inkMutedLight = Color(0xFF9AA0A6);

  // Feedback
  static const danger = Color(0xFFE5484D);
  static const warning = Color(0xFFF5A524);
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
