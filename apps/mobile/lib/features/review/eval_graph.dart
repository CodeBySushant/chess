import 'package:flutter/material.dart';

import 'review_math.dart';

/// Evaluation over the game as White's win percentage. Tap or drag to jump to a position.
class EvalGraph extends StatelessWidget {
  const EvalGraph({
    super.key,
    required this.evals,
    required this.currentPly,
    required this.onSelect,
    this.marks = const {},
    this.height = 96,
  });

  /// White-POV centipawns, one per position.
  final List<int> evals;

  /// Position index currently shown (0 = start).
  final int currentPly;
  final ValueChanged<int> onSelect;

  /// Position index -> colour of a dot (mistakes/blunders).
  final Map<int, Color> marks;
  final double height;

  int _indexAt(double dx, double width) {
    if (evals.length < 2) return 0;
    return (dx / width * (evals.length - 1)).round().clamp(0, evals.length - 1).toInt();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: 'Evaluation graph',
      child: LayoutBuilder(
        builder: (context, c) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => onSelect(_indexAt(d.localPosition.dx, c.maxWidth)),
          onHorizontalDragUpdate: (d) => onSelect(_indexAt(d.localPosition.dx, c.maxWidth)),
          child: CustomPaint(
            size: Size(c.maxWidth, height),
            painter: _GraphPainter(
              evals: evals,
              current: currentPly,
              marks: marks,
              darkFill: const Color(0xFF2A2D31),
              lightFill: const Color(0xFFE9E6DE),
              line: scheme.primary,
            ),
          ),
        ),
      ),
    );
  }
}

class _GraphPainter extends CustomPainter {
  _GraphPainter({
    required this.evals,
    required this.current,
    required this.marks,
    required this.darkFill,
    required this.lightFill,
    required this.line,
  });

  final List<int> evals;
  final int current;
  final Map<int, Color> marks;
  final Color darkFill;
  final Color lightFill;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(8)), Paint()..color = darkFill);
    if (evals.isEmpty) return;

    double x(int i) => evals.length == 1 ? 0 : i / (evals.length - 1) * size.width;
    double y(int i) => size.height * (1 - winPercent(evals[i]) / 100);

    // White's share of the graph, filled from the bottom.
    final area = Path()..moveTo(0, size.height);
    for (var i = 0; i < evals.length; i++) {
      area.lineTo(x(i), y(i));
    }
    area
      ..lineTo(size.width, size.height)
      ..close();
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(rect, const Radius.circular(8)));
    canvas.drawPath(area, Paint()..color = lightFill);

    // Midline (equal position).
    canvas.drawLine(
      Offset(0, size.height / 2),
      Offset(size.width, size.height / 2),
      Paint()
        ..color = line.withValues(alpha: 0.35)
        ..strokeWidth = 1,
    );

    for (final e in marks.entries) {
      if (e.key < evals.length) canvas.drawCircle(Offset(x(e.key), y(e.key)), 3.5, Paint()..color = e.value);
    }

    final cx = x(current.clamp(0, evals.length - 1).toInt());
    canvas.drawLine(
      Offset(cx, 0),
      Offset(cx, size.height),
      Paint()
        ..color = line
        ..strokeWidth = 2,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GraphPainter o) => o.evals != evals || o.current != current || o.marks != marks;
}
