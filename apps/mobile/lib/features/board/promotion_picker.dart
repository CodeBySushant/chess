import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../chess/chess_position.dart';
import '../../core/theme/tokens.dart';

/// Asks which piece to promote to. Returns q/r/b/n, or null if dismissed.
Future<String?> showPromotionPicker(BuildContext context, Side side) {
  final prefix = side == Side.white ? 'w' : 'b';
  const options = [('q', 'Q', 'Queen'), ('r', 'R', 'Rook'), ('b', 'B', 'Bishop'), ('n', 'N', 'Knight')];
  return showModalBottomSheet<String>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(KSpace.lg, 0, KSpace.lg, KSpace.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Promote to', style: Theme.of(ctx).textTheme.titleMedium),
            const SizedBox(height: KSpace.lg),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (final (code, letter, name) in options)
                  Semantics(
                    label: name,
                    button: true,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(KRadius.md),
                      onTap: () => Navigator.pop(ctx, code),
                      child: Padding(
                        padding: const EdgeInsets.all(KSpace.sm),
                        child: SvgPicture.asset('assets/pieces/cburnett/$prefix$letter.svg', width: 64, height: 64),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
