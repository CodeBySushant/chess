import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../chess/engine/engine_level.dart';

/// How each engine level presents itself as an opponent. Blurbs describe the
/// real engine settings (depth, randomness, blunder chance) in plain words.
class Bot {
  const Bot(this.level, this.piece, this.blurb, this.color);

  final EngineLevel level;

  /// Piece used as the bot's avatar.
  final String piece;
  final String blurb;
  final Color color;

  String get name => level.name;
  int get rating => level.approxRating;

  static final all = <Bot>[
    Bot(EngineLevel.byId(1), 'wP', 'Just learning the moves. Often leaves pieces hanging.', const Color(0xFF6FBF73)),
    Bot(EngineLevel.byId(2), 'wN', 'Knows the basics but misses simple tactics.', const Color(0xFF4C9BE8)),
    Bot(EngineLevel.byId(3), 'wB', 'Plays sensible chess and takes free material.', const Color(0xFF8B6CF0)),
    Bot(EngineLevel.byId(4), 'wR', 'Looks a few moves ahead and rarely blunders.', const Color(0xFFE0883A)),
    Bot(EngineLevel.byId(5), 'wQ', 'Calculates deeper and never gives a piece away.', const Color(0xFFD9463E)),
  ];

  static Bot byLevel(int id) => all.firstWhere((b) => b.level.id == id, orElse: () => all[2]);
}

/// Round avatar with the bot's piece on its colour.
class BotAvatar extends StatelessWidget {
  const BotAvatar({super.key, required this.bot, this.size = 56, this.selected = false});

  final Bot bot;
  final double size;
  final bool selected;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(size * 0.16),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [bot.color, Color.lerp(bot.color, Colors.black, 0.45)!],
          ),
          border: Border.all(color: selected ? Colors.white : Colors.white.withValues(alpha: 0.15), width: selected ? 3 : 1.5),
          boxShadow: selected ? [BoxShadow(color: bot.color.withValues(alpha: 0.5), blurRadius: 12)] : null,
        ),
        child: SvgPicture.asset('assets/pieces/cburnett/${bot.piece}.svg', excludeFromSemantics: true),
      );
}
