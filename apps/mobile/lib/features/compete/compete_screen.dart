import 'package:flutter/material.dart';

import '../../core/widgets/coming_soon.dart';

class CompeteScreen extends StatelessWidget {
  const CompeteScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Compete')),
        body: const ComingSoon(
          icon: Icons.emoji_events_outlined,
          title: 'Online play is coming',
          message: 'Competing needs accounts and our game server, which are next on the roadmap.',
          planned: [
            'Rated online games',
            'Leaderboards',
            'Arena and Swiss tournaments',
            'Clubs and team battles',
          ],
        ),
      );
}
