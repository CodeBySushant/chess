import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/tokens.dart';
import '../../core/widgets/ui_kit.dart';
import 'learn_content.dart';
import 'learn_progress.dart';

/// Loads the Learn content and builds [builder] with it, with loading and error states.
class WithLearnContent extends ConsumerWidget {
  const WithLearnContent({super.key, required this.builder});
  final Widget Function(BuildContext context, LearnContent content) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref.watch(learnContentProvider).when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => LearnMessage(icon: Icons.error_outline, text: 'Could not load lessons.\n$e'),
        data: (c) => builder(context, c),
      );
}

class LearnMessage extends StatelessWidget {
  const LearnMessage({super.key, required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(KSpace.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 40, color: Theme.of(context).colorScheme.onSurfaceVariant),
              const SizedBox(height: KSpace.md),
              Text(text, textAlign: TextAlign.center),
            ],
          ),
        ),
      );
}

/// Bookmark toggle for an app bar.
class SaveButton extends ConsumerWidget {
  const SaveButton({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(learnProgressProvider.select((p) => p.isSaved(id)));
    return IconButton(
      tooltip: saved ? 'Remove from saved' : 'Save',
      icon: Icon(saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded),
      color: saved ? accentGold(context) : null,
      onPressed: () => ref.read(learnProgressProvider.notifier).toggleSaved(id),
    );
  }
}

/// Coloured rounded icon box used in Learn lists and tiles.
class IconBox extends StatelessWidget {
  const IconBox({super.key, required this.icon, required this.color, this.size = 44});
  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(size * 0.28),
        ),
        child: Icon(icon, color: color, size: size * 0.55),
      );
}

/// List row: icon box, title, subtitle, optional done tick, chevron.
class LearnRow extends StatelessWidget {
  const LearnRow({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.done = false,
    this.trailing,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool done;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Tappable(
        onTap: onTap,
        color: scheme.surfaceContainer,
        border: scheme.outline,
        radius: 16,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              IconBox(icon: icon, color: color),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                    Text(
                      subtitle,
                      style: t.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (trailing != null) trailing!,
              if (done) const Icon(Icons.check_circle_rounded, color: KColors.emerald, size: 22),
              Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

/// Small section heading.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.action});
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 10),
        child: Row(
          children: [
            Expanded(
              child: Text(text, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
            ),
            if (action != null) action!,
          ],
        ),
      );
}

// One accent for every Learn icon keeps the screens calm.
const kLessonColor = KColors.gold;
const kOpeningColor = KColors.gold;
const kEndgameColor = KColors.gold;
const kPuzzleColor = KColors.gold;
