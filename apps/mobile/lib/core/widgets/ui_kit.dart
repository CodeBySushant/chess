import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Gold that stays readable: bright on dark backgrounds, deeper on light ones.
Color accentGold(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark ? KColors.goldLight : KColors.goldInk;

const kCardRadius = 18.0;

/// Photo across the top of a tab that fades into the background on the left and bottom.
class HeroBackdrop extends StatelessWidget {
  const HeroBackdrop({super.key, this.asset = 'assets/images/home_hero.jpg', this.maxHeight = 460});

  final String asset;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    final bg = Theme.of(context).scaffoldBackgroundColor;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final width = MediaQuery.sizeOf(context).width;
    final height = (width * 0.95).clamp(280.0, maxHeight);
    return Positioned(
      top: 0,
      right: 0,
      left: 0,
      height: height,
      child: IgnorePointer(
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Slightly desaturated and dimmed so the photo reads rich rather than loud.
            ColorFiltered(
              colorFilter: ColorFilter.matrix(_tone(saturation: 0.78, brightness: dark ? 0.88 : 1.0)),
              child: Image.asset(asset, fit: BoxFit.cover, alignment: const Alignment(0.75, 0), excludeFromSemantics: true),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [bg, bg.withValues(alpha: 0.85), bg.withValues(alpha: 0.1)],
                  stops: const [0.0, 0.42, 0.85],
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [bg.withValues(alpha: 0), bg.withValues(alpha: 0), bg],
                  stops: const [0.0, 0.6, 1.0],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Colour matrix that scales saturation and brightness.
List<double> _tone({required double saturation, required double brightness}) {
  const r = 0.2126, g = 0.7152, b = 0.0722;
  final s = saturation, k = brightness;
  return [
    ((1 - s) * r + s) * k, (1 - s) * g * k, (1 - s) * b * k, 0, 0,
    (1 - s) * r * k, ((1 - s) * g + s) * k, (1 - s) * b * k, 0, 0,
    (1 - s) * r * k, (1 - s) * g * k, ((1 - s) * b + s) * k, 0, 0,
    0, 0, 0, 1, 0,
  ];
}

/// Rounded, inked card surface.
class Tappable extends StatelessWidget {
  const Tappable({
    super.key,
    required this.onTap,
    required this.child,
    this.color,
    this.gradient,
    this.border,
    this.shadow,
    this.radius = kCardRadius,
  });

  final VoidCallback? onTap;
  final Widget child;
  final Color? color;
  final Gradient? gradient;
  final Color? border;
  final Color? shadow;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        color: gradient == null ? color : null,
        gradient: gradient,
        border: border == null ? null : Border.all(color: border!),
        boxShadow: shadow == null ? null : [BoxShadow(color: shadow!, blurRadius: 18, offset: const Offset(0, 6))],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(borderRadius: r, onTap: onTap, child: child),
      ),
    );
  }
}

/// Plain card panel matching [Tappable] without the ink.
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(18)});
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(kCardRadius),
        border: Border.all(color: scheme.outline),
      ),
      child: child,
    );
  }
}

/// A single line that shrinks slightly instead of cutting off with "...".
class OneLine extends StatelessWidget {
  const OneLine(this.text, {super.key, this.style});
  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(text, style: style, maxLines: 1),
      );
}

void showNotificationsSheet(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    builder: (ctx) => const SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(KSpace.xl, 0, KSpace.xl, KSpace.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.notifications_none, size: 40),
            SizedBox(height: KSpace.md),
            Text('No notifications yet'),
            SizedBox(height: KSpace.xs),
            Text(
              'Challenges and tournament updates will appear here once online play arrives.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    ),
  );
}
