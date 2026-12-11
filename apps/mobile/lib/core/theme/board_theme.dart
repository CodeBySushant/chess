import 'package:flutter/material.dart';

/// Colours for the chessboard surface. Original palettes.
@immutable
class BoardTheme {
  const BoardTheme({
    required this.id,
    required this.name,
    required this.light,
    required this.dark,
    required this.lastMove,
    required this.selected,
    required this.hint,
    required this.check,
    this.premium = false,
  });

  final String id;
  final String name;
  final Color light;
  final Color dark;

  /// Overlays (drawn with alpha on top of square colour).
  final Color lastMove;
  final Color selected;
  final Color hint;
  final Color check;
  final bool premium;

  static const emerald = BoardTheme(
    id: 'emerald',
    name: 'Emerald',
    light: Color(0xFFE8E6D9),
    dark: Color(0xFF5F8A6E),
    lastMove: Color(0x66E6C35C),
    selected: Color(0x8010B981),
    hint: Color(0x40121314),
    check: Color(0xB3E5484D),
  );

  static const walnut = BoardTheme(
    id: 'walnut',
    name: 'Walnut',
    light: Color(0xFFEBD8B7),
    dark: Color(0xFFA77B55),
    lastMove: Color(0x66D9C34A),
    selected: Color(0x8010B981),
    hint: Color(0x40121314),
    check: Color(0xB3E5484D),
  );

  static const slate = BoardTheme(
    id: 'slate',
    name: 'Slate',
    light: Color(0xFFDCE1E5),
    dark: Color(0xFF7A8A99),
    lastMove: Color(0x66E6C35C),
    selected: Color(0x8010B981),
    hint: Color(0x40121314),
    check: Color(0xB3E5484D),
  );

  static const all = [emerald, walnut, slate];
}
