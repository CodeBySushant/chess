import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../chess/chess_position.dart';
import '../../core/theme/board_theme.dart';
import '../../core/theme/tokens.dart';

const _files = ['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h'];

/// Interactive chessboard. Stateless about chess rules: the parent supplies pieces,
/// legal targets for the selected square, and handles taps/moves.
class ChessBoard extends StatefulWidget {
  const ChessBoard({
    super.key,
    required this.pieces,
    required this.onTapSquare,
    required this.onMove,
    required this.canPickUp,
    this.theme = BoardTheme.emerald,
    this.flipped = false,
    this.selected,
    this.targets = const {},
    this.lastMove,
    this.checkSquare,
    this.showCoordinates = true,
    this.showLegalHints = true,
    this.arrow,
    this.arrowColor = const Color(0xCC5DAE87),
    this.premove,
    this.pieceSet = 'cburnett',
  });

  final Map<String, BoardPiece> pieces;
  final BoardTheme theme;
  final bool flipped;
  final String? selected;
  final Set<String> targets;
  final ChessMove? lastMove;
  final String? checkSquare;
  final bool showCoordinates;

  /// Draw dots/rings on legal targets. Moves stay legal-only either way.
  final bool showLegalHints;

  /// Optional arrow (e.g. the engine's suggested move in review).
  final ChessMove? arrow;
  final Color arrowColor;

  /// Queued premove, highlighted until it's played or cancelled.
  final ChessMove? premove;
  final String pieceSet;

  /// Whether a piece of this side may be dragged/selected now.
  final bool Function(Side side) canPickUp;
  final ValueChanged<String> onTapSquare;

  /// Called when the user completes a move gesture onto a legal target.
  final void Function(String from, String to) onMove;

  @override
  State<ChessBoard> createState() => _ChessBoardState();
}

class _ChessBoardState extends State<ChessBoard> {
  String? _dragFrom;
  Offset? _dragPos;

  /// Destination of a move made by dragging; that piece is not slide-animated.
  String? _droppedOn;

  String _squareAt(Offset local, double sq) {
    var col = (local.dx / sq).floor().clamp(0, 7).toInt();
    var row = (local.dy / sq).floor().clamp(0, 7).toInt();
    if (widget.flipped) {
      col = 7 - col;
      row = 7 - row;
    }
    return '${_files[col]}${8 - row}';
  }

  Offset _originOf(String square, double sq) {
    var col = _files.indexOf(square[0]);
    var row = 8 - int.parse(square[1]);
    if (widget.flipped) {
      col = 7 - col;
      row = 7 - row;
    }
    return Offset(col * sq, row * sq);
  }

  /// New square -> previous square, for pieces that moved in the last update.
  Map<String, String> _slides = const {};
  int _slideSeq = 0;

  @override
  void didUpdateWidget(covariant ChessBoard old) {
    super.didUpdateWidget(old);
    if (!identical(old.pieces, widget.pieces)) {
      // Null means the position didn't change (e.g. a rebuild for selection): keep any slide running.
      final slides = _diff(old.pieces, widget.pieces, widget.lastMove);
      if (slides != null) {
        _slides = slides..remove(_droppedOn);
        _slideSeq++;
        _droppedOn = null;
      }
    }
  }

  /// Pairs squares a piece left with squares a piece of the same kind arrived on, so any move
  /// (castling rook, take-back, stepping through a replay) animates, not only the last move.
  static Map<String, String>? _diff(Map<String, BoardPiece> before, Map<String, BoardPiece> after, ChessMove? last) {
    final vacated = <String>[
      for (final e in before.entries)
        if (after[e.key]?.code != e.value.code) e.key,
    ];
    final arrived = <String>[
      for (final e in after.entries)
        if (before[e.key]?.code != e.value.code) e.key,
    ];
    if (vacated.isEmpty && arrived.isEmpty) return null;
    if (arrived.length > 4) return <String, String>{}; // a whole new position (reset/load): just redraw

    int dist(String a, String b) =>
        (a.codeUnitAt(0) - b.codeUnitAt(0)).abs() + (a.codeUnitAt(1) - b.codeUnitAt(1)).abs();

    final out = <String, String>{};
    final used = <String>{};
    for (final to in arrived) {
      final code = after[to]!.code;
      String? best;
      for (final from in vacated) {
        if (used.contains(from) || before[from]!.code != code) continue;
        if (best == null || dist(from, to) < dist(best, to)) best = from;
      }
      // Promotion: the new piece came from the pawn's square.
      if (best == null && last != null && last.to == to && vacated.contains(last.from) && !used.contains(last.from)) {
        best = last.from;
      }
      if (best != null) {
        used.add(best);
        out[to] = best;
      }
    }
    return out;
  }

  void _handleTap(String square) {
    if (widget.selected != null && widget.targets.contains(square)) {
      _droppedOn = null;
      widget.onMove(widget.selected!, square);
    } else {
      widget.onTapSquare(square);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest.shortestSide;
          final sq = size / 8;

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) => _handleTap(_squareAt(d.localPosition, sq)),
            onPanStart: (d) {
              final from = _squareAt(d.localPosition, sq);
              final piece = widget.pieces[from];
              if (piece == null || !widget.canPickUp(piece.side)) return;
              if (widget.selected != from) widget.onTapSquare(from);
              setState(() {
                _dragFrom = from;
                _dragPos = d.localPosition;
              });
            },
            onPanUpdate: (d) {
              if (_dragFrom != null) setState(() => _dragPos = d.localPosition);
            },
            onPanEnd: (_) {
              final from = _dragFrom;
              final pos = _dragPos;
              setState(() {
                _dragFrom = null;
                _dragPos = null;
              });
              if (from == null || pos == null) return;
              final to = _squareAt(pos, sq);
              if (to != from && widget.targets.contains(to)) {
                _droppedOn = to;
                widget.onMove(from, to);
              }
            },
            onPanCancel: () => setState(() {
              _dragFrom = null;
              _dragPos = null;
            }),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Squares, highlights, coordinates.
                Positioned.fill(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _BoardPainter(
                        theme: widget.theme,
                        flipped: widget.flipped,
                        selected: widget.selected,
                        lastMove: widget.lastMove,
                        checkSquare: widget.checkSquare,
                        premove: widget.premove,
                        hover: _dragPos == null ? null : _squareAt(_dragPos!, sq),
                        showCoordinates: widget.showCoordinates,
                        coordStyle: Theme.of(context).textTheme.labelSmall ?? const TextStyle(),
                      ),
                    ),
                  ),
                ),
                // Pieces.
                for (final e in widget.pieces.entries)
                  if (e.key != _dragFrom) _positionedPiece(e.key, e.value, sq),
                // Legal-move hints above pieces so capture rings are visible.
                if (widget.showLegalHints)
                  for (final t in widget.targets)
                  Positioned(
                    left: _originOf(t, sq).dx,
                    top: _originOf(t, sq).dy,
                    width: sq,
                    height: sq,
                    child: IgnorePointer(
                      child: _MoveHint(capture: widget.pieces.containsKey(t), color: widget.theme.hint),
                    ),
                  ),
                if (widget.arrow != null)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _ArrowPainter(
                          from: _originOf(widget.arrow!.from, sq) + Offset(sq / 2, sq / 2),
                          to: _originOf(widget.arrow!.to, sq) + Offset(sq / 2, sq / 2),
                          color: widget.arrowColor,
                          width: sq * 0.18,
                        ),
                      ),
                    ),
                  ),
                // Dragged piece, lifted and slightly enlarged under the finger.
                if (_dragFrom != null && _dragPos != null && widget.pieces[_dragFrom] != null)
                  Positioned(
                    left: _dragPos!.dx - sq * 0.65,
                    top: _dragPos!.dy - sq * 0.95,
                    width: sq * 1.3,
                    height: sq * 1.3,
                    child: IgnorePointer(child: _PieceImage(widget.pieces[_dragFrom]!, widget.pieceSet)),
                  ),
                // Accessibility: one tappable node per square.
                for (final s in ChessPosition.allSquares)
                  Positioned(
                    left: _originOf(s, sq).dx,
                    top: _originOf(s, sq).dy,
                    width: sq,
                    height: sq,
                    child: Semantics(
                      label: _squareLabel(s),
                      button: true,
                      onTap: () => _handleTap(s),
                      child: const SizedBox.expand(),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _positionedPiece(String square, BoardPiece piece, double sq) {
    final target = _originOf(square, sq);
    final from = _slides[square];
    final child = _PieceImage(piece, widget.pieceSet);

    if (from == null) {
      return Positioned(left: target.dx, top: target.dy, width: sq, height: sq, child: child);
    }
    final start = _originOf(from, sq) - target;
    return Positioned(
      left: target.dx,
      top: target.dy,
      width: sq,
      height: sq,
      child: TweenAnimationBuilder<Offset>(
        key: ValueKey('slide-$_slideSeq-$square'),
        tween: Tween(begin: start, end: Offset.zero),
        duration: KMotion.medium,
        curve: KMotion.curve,
        builder: (_, offset, c) => Transform.translate(offset: offset, child: c),
        child: child,
      ),
    );
  }

  String _squareLabel(String s) {
    final p = widget.pieces[s];
    if (p == null) return s;
    final side = p.side == Side.white ? 'white' : 'black';
    return '$s, $side ${p.kind.name}';
  }
}

class _PieceImage extends StatelessWidget {
  const _PieceImage(this.piece, this.set);
  final BoardPiece piece;
  final String set;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(2),
        child: SvgPicture.asset('assets/pieces/$set/${piece.code}.svg', fit: BoxFit.contain),
      );
}

class _MoveHint extends StatelessWidget {
  const _MoveHint({required this.capture, required this.color});
  final bool capture;
  final Color color;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (_, c) {
          final s = c.maxWidth;
          return Center(
            child: capture
                ? Container(
                    width: s * 0.92,
                    height: s * 0.92,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: color, width: s * 0.09),
                    ),
                  )
                : Container(
                    width: s * 0.3,
                    height: s * 0.3,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: color),
                  ),
          );
        },
      );
}

class _BoardPainter extends CustomPainter {
  _BoardPainter({
    required this.theme,
    required this.flipped,
    required this.selected,
    required this.lastMove,
    required this.checkSquare,
    required this.premove,
    required this.hover,
    required this.showCoordinates,
    required this.coordStyle,
  });

  final BoardTheme theme;
  final bool flipped;
  final String? selected;
  final ChessMove? lastMove;
  final String? checkSquare;
  final ChessMove? premove;
  final String? hover;
  final bool showCoordinates;
  final TextStyle coordStyle;

  @override
  void paint(Canvas canvas, Size size) {
    final sq = size.width / 8;
    final paint = Paint();

    Rect rectOf(String s) {
      var col = _files.indexOf(s[0]);
      var row = 8 - int.parse(s[1]);
      if (flipped) {
        col = 7 - col;
        row = 7 - row;
      }
      return Rect.fromLTWH(col * sq, row * sq, sq, sq);
    }

    for (var row = 0; row < 8; row++) {
      for (var col = 0; col < 8; col++) {
        paint.color = (row + col).isEven ? theme.light : theme.dark;
        canvas.drawRect(Rect.fromLTWH(col * sq, row * sq, sq, sq), paint);
      }
    }

    if (lastMove != null) {
      paint.color = theme.lastMove;
      canvas.drawRect(rectOf(lastMove!.from), paint);
      canvas.drawRect(rectOf(lastMove!.to), paint);
    }
    if (premove != null) {
      paint.color = const Color(0x803B82F6); // blue: queued, not yet played
      canvas.drawRect(rectOf(premove!.from), paint);
      canvas.drawRect(rectOf(premove!.to), paint);
    }
    if (selected != null) {
      paint.color = theme.selected;
      canvas.drawRect(rectOf(selected!), paint);
    }
    if (hover != null) {
      final r = rectOf(hover!);
      canvas.drawRect(
        r.deflate(sq * 0.03),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = sq * 0.06
          ..color = Colors.white.withValues(alpha: 0.6),
      );
    }
    if (checkSquare != null) {
      final r = rectOf(checkSquare!);
      canvas.drawCircle(
        r.center,
        sq * 0.55,
        Paint()
          ..shader = RadialGradient(colors: [theme.check, theme.check.withValues(alpha: 0)])
              .createShader(Rect.fromCircle(center: r.center, radius: sq * 0.55)),
      );
    }

    if (showCoordinates) {
      final fontSize = (sq * 0.2).clamp(8.0, 13.0);
      for (var i = 0; i < 8; i++) {
        // Rank numbers on the left edge, file letters on the bottom edge.
        final rank = flipped ? i + 1 : 8 - i;
        final file = _files[flipped ? 7 - i : i];
        _text(
          canvas,
          '$rank',
          Offset(sq * 0.05, i * sq + sq * 0.03),
          fontSize,
          i.isEven ? theme.dark : theme.light,
        );
        _text(
          canvas,
          file,
          Offset(i * sq + sq * 0.80, 7 * sq + sq * 0.72),
          fontSize,
          (7 + i).isEven ? theme.dark : theme.light,
        );
      }
    }
  }

  void _text(Canvas c, String s, Offset at, double fontSize, Color color) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: coordStyle.copyWith(fontSize: fontSize, color: color, fontWeight: FontWeight.w700)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, at);
  }

  @override
  bool shouldRepaint(_BoardPainter o) =>
      o.theme != theme ||
      o.flipped != flipped ||
      o.selected != selected ||
      o.lastMove != lastMove ||
      o.checkSquare != checkSquare ||
      o.premove != premove ||
      o.hover != hover ||
      o.showCoordinates != showCoordinates;
}

class _ArrowPainter extends CustomPainter {
  _ArrowPainter({required this.from, required this.to, required this.color, required this.width});
  final Offset from;
  final Offset to;
  final Color color;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final delta = to - from;
    final len = delta.distance;
    if (len < 1) return;
    final dir = delta / len;
    final normal = Offset(-dir.dy, dir.dx);
    final headLen = width * 2.2;
    final headHalf = width * 1.4;
    final shaftEnd = to - dir * headLen;

    final paint = Paint()..color = color;
    final shaft = Path()
      ..moveTo((from + normal * width / 2).dx, (from + normal * width / 2).dy)
      ..lineTo((shaftEnd + normal * width / 2).dx, (shaftEnd + normal * width / 2).dy)
      ..lineTo((shaftEnd + normal * headHalf).dx, (shaftEnd + normal * headHalf).dy)
      ..lineTo(to.dx, to.dy)
      ..lineTo((shaftEnd - normal * headHalf).dx, (shaftEnd - normal * headHalf).dy)
      ..lineTo((shaftEnd - normal * width / 2).dx, (shaftEnd - normal * width / 2).dy)
      ..lineTo((from - normal * width / 2).dx, (from - normal * width / 2).dy)
      ..close();
    canvas.drawPath(shaft, paint);
  }

  @override
  bool shouldRepaint(_ArrowPainter o) => o.from != from || o.to != to || o.color != color || o.width != width;
}
