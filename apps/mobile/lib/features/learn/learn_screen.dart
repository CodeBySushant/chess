import 'package:flutter/material.dart';

import '../../core/widgets/coming_soon.dart';

class LearnScreen extends StatelessWidget {
  const LearnScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Learn')),
        body: const ComingSoon(
          icon: Icons.school_outlined,
          title: 'Puzzles and lessons are coming',
          message: 'Meanwhile, review your finished games from the Profile tab to see where they turned.',
          planned: [
            'Daily puzzle and streaks',
            'Puzzle Rush',
            'Rated tactics puzzles',
            'Opening and endgame trainers',
          ],
        ),
      );
}
