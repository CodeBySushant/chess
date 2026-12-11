import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/theme/tokens.dart';
import 'learn_content.dart';

/// Gold piece under a spotlight on a dark board, used for topic cards and headers.
class TopicArt extends StatelessWidget {
  const TopicArt({super.key, required this.topic, this.large = false});

  final LearnTopic topic;
  final bool large;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(large ? 18 : 14),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF2A2318), Color(0xFF14110C)],
          ),
        ),
        child: LayoutBuilder(
          builder: (context, c) {
            final h = c.maxHeight;
            return Stack(
              alignment: Alignment.center,
              children: [
                // Spotlight.
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(0, -0.1),
                        radius: 0.75,
                        colors: [KColors.gold.withValues(alpha: 0.35), Colors.transparent],
                      ),
                    ),
                  ),
                ),
                // Board floor.
                Positioned(
                  bottom: h * 0.06,
                  child: Container(
                    width: h * 1.3,
                    height: h * 0.22,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.all(Radius.elliptical(h * 0.65, h * 0.11)),
                      gradient: RadialGradient(
                        colors: [KColors.goldDeep.withValues(alpha: 0.55), Colors.transparent],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: h * 0.12,
                  child: SvgPicture.asset(
                    'assets/pieces/cburnett/${topic.piece}.svg',
                    height: h * 0.72,
                    colorFilter: const ColorFilter.mode(KColors.goldLight, BlendMode.modulate),
                    excludeFromSemantics: true,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
