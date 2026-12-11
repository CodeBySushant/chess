import 'package:flutter/material.dart';

import '../../core/theme/tokens.dart';
import 'achievements.dart';

/// Shield badge for an achievement. Coloured when earned, grey with a lock when not.
class TrophyBadge extends StatelessWidget {
  const TrophyBadge({super.key, required this.status, this.size = 56});

  final AchievementStatus status;
  final double size;

  @override
  Widget build(BuildContext context) {
    final a = status.achievement;
    final earned = status.earned;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final base = earned ? a.color : (dark ? const Color(0xFF3A404B) : const Color(0xFFC9CDD3));
    return Tooltip(
      message: '${a.title}${earned ? '' : ' (locked)'}',
      child: Semantics(
        label: '${a.title}, ${earned ? 'earned' : 'locked'}',
        child: SizedBox(
          width: size,
          height: size * 1.15,
          child: CustomPaint(
            painter: _ShieldPainter(base: base, earned: earned),
            child: Center(
              child: Padding(
                padding: EdgeInsets.only(bottom: size * 0.12),
                child: Icon(
                  earned ? a.icon : Icons.lock_rounded,
                  size: size * (earned ? 0.46 : 0.36),
                  color: earned ? Colors.white : Colors.white.withValues(alpha: dark ? 0.45 : 0.9),
                  shadows: earned ? const [Shadow(color: Color(0x66000000), blurRadius: 4, offset: Offset(0, 1))] : null,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ShieldPainter extends CustomPainter {
  _ShieldPainter({required this.base, required this.earned});

  final Color base;
  final bool earned;

  Path _shield(Size s, double inset) {
    final w = s.width, h = s.height;
    final l = inset, r = w - inset, t = inset, b = h - inset;
    final mid = w / 2;
    return Path()
      ..moveTo(mid, t)
      ..quadraticBezierTo(mid + (r - mid) * 0.55, t + h * 0.07, r, t + h * 0.08)
      ..lineTo(r, t + h * 0.45)
      ..quadraticBezierTo(r, b - h * 0.2, mid, b)
      ..quadraticBezierTo(l, b - h * 0.2, l, t + h * 0.45)
      ..lineTo(l, t + h * 0.08)
      ..quadraticBezierTo(mid - (mid - l) * 0.55, t + h * 0.07, mid, t)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final outer = _shield(size, 1);
    final inner = _shield(size, size.width * 0.1);
    final hsl = HSLColor.fromColor(base);
    final light = hsl.withLightness((hsl.lightness + 0.15).clamp(0.0, 1.0)).toColor();
    final deep = hsl.withLightness((hsl.lightness - 0.18).clamp(0.0, 1.0)).toColor();

    if (earned) {
      canvas.drawShadow(outer, Colors.black, 4, false);
    }
    // Rim.
    canvas.drawPath(
      outer,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: earned ? const [KColors.goldLight, KColors.goldDeep] : [light, deep],
        ).createShader(Offset.zero & size),
    );
    // Face.
    canvas.drawPath(
      inner,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [light, deep],
        ).createShader(Offset.zero & size),
    );
    // Soft highlight on the top half.
    canvas.save();
    canvas.clipPath(inner);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height * 0.42),
      Paint()..color = Colors.white.withValues(alpha: earned ? 0.12 : 0.06),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ShieldPainter old) => old.base != base || old.earned != earned;
}
