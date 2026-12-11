import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../chess/chess_position.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/ui_kit.dart';
import '../board/chess_board.dart';
import '../settings/settings_controller.dart';
import 'learn_common.dart';
import 'learn_content.dart';
import 'learn_progress.dart';
import 'line_trainer.dart';

/// One interactive lesson: explanation, then the player finds the moves.
class LessonScreen extends StatelessWidget {
  const LessonScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context) => WithLearnContent(
        builder: (context, c) {
          final lesson = c.lesson(id);
          if (lesson == null) {
            return Scaffold(
              appBar: AppBar(),
              body: const LearnMessage(icon: Icons.search_off, text: 'This lesson no longer exists.'),
            );
          }
          final inTopic = c.lessonsFor(lesson.topic);
          final i = inTopic.indexOf(lesson);
          final next = i >= 0 && i + 1 < inTopic.length ? inTopic[i + 1] : null;
          return _LessonView(lesson: lesson, next: next);
        },
      );
}

class _LessonView extends ConsumerStatefulWidget {
  const _LessonView({required this.lesson, required this.next});
  final Lesson lesson;
  final Lesson? next;

  @override
  ConsumerState<_LessonView> createState() => _LessonViewState();
}

class _LessonViewState extends ConsumerState<_LessonView> {
  int _step = 0;
  bool _stepDone = false;
  int _attempt = 0; // bumps the trainer key to restart a step

  LessonStep get _current => widget.lesson.steps[_step];
  bool get _last => _step == widget.lesson.steps.length - 1;
  bool get _finished => _last && _stepDone;

  @override
  void initState() {
    super.initState();
    _stepDone = _current.readOnly;
  }

  void _onStepComplete(bool _) {
    setState(() => _stepDone = true);
    if (_last) ref.read(learnProgressProvider.notifier).completeLesson(widget.lesson.id);
  }

  void _nextStep() {
    setState(() {
      _step++;
      _attempt = 0;
      _stepDone = _current.readOnly;
    });
    if (_last && _current.readOnly) ref.read(learnProgressProvider.notifier).completeLesson(widget.lesson.id);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final steps = widget.lesson.steps;
    final step = _current;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.lesson.title),
        actions: [SaveButton(id: widget.lesson.id)],
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(KSpace.lg, 4, KSpace.lg, 0),
                  child: Row(
                    children: [
                      Text(
                        'Step ${_step + 1} of ${steps.length}',
                        style: t.labelLarge?.copyWith(color: accentGold(context), fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: (_step + (_stepDone ? 1 : 0)) / steps.length,
                            minHeight: 6,
                            backgroundColor: scheme.outline.withValues(alpha: 0.5),
                            color: accentGold(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(KSpace.lg, 12, KSpace.lg, 4),
                  child: Panel(
                    padding: const EdgeInsets.all(14),
                    child: Text(step.text, style: t.bodyLarge),
                  ),
                ),
                if (step.readOnly)
                  _StaticBoard(fen: step.fen)
                else
                  LineTrainer(
                    key: ValueKey('${widget.lesson.id}-$_step-$_attempt'),
                    fen: step.fen,
                    moves: step.moves,
                    playerSide: step.playerSide,
                    prompt: 'Your move as ${step.playerSide == Side.white ? 'White' : 'Black'}',
                    onComplete: _onStepComplete,
                  ),
                if (_stepDone) ...[
                  if (step.done != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(KSpace.lg, 14, KSpace.lg, 0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.lightbulb_rounded, color: KColors.emerald),
                          const SizedBox(width: 8),
                          Expanded(child: Text(step.done!, style: t.bodyMedium)),
                        ],
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(KSpace.lg, 16, KSpace.lg, 0),
                    child: _finished ? _FinishButtons(next: widget.next, onRetry: _restart) : _nextButton(),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _nextButton() => Row(
        children: [
          if (!_current.readOnly) ...[
            Expanded(
              child: OutlinedButton(
                onPressed: () => setState(() {
                  _attempt++;
                  _stepDone = false;
                }),
                child: const Text('Again'),
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(flex: 2, child: FilledButton(onPressed: _nextStep, child: const Text('Next step'))),
        ],
      );

  void _restart() => setState(() {
        _step = 0;
        _attempt++;
        _stepDone = _current.readOnly;
      });
}

class _FinishButtons extends StatelessWidget {
  const _FinishButtons({required this.next, required this.onRetry});
  final Lesson? next;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Icon(Icons.emoji_events_rounded, color: KColors.emerald),
            const SizedBox(width: 8),
            Text('Lesson complete', style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: OutlinedButton(onPressed: onRetry, child: const Text('Repeat'))),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: next == null
                  ? FilledButton(onPressed: () => context.pop(), child: const Text('Done'))
                  : FilledButton(
                      onPressed: () => context.pushReplacement('/lessons/${next!.id}'),
                      child: Text('Next: ${next!.title}', overflow: TextOverflow.ellipsis),
                    ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Non-interactive board for read-only steps.
class _StaticBoard extends ConsumerWidget {
  const _StaticBoard({required this.fen});
  final String fen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final pos = ChessPosition(fen);
    return Padding(
      padding: const EdgeInsets.only(top: KSpace.md),
      child: ChessBoard(
        pieces: {
          for (final sq in ChessPosition.allSquares)
            if (pos.pieceAt(sq) != null) sq: pos.pieceAt(sq)!,
        },
        theme: s.boardTheme,
        showCoordinates: s.coordinates,
        flipped: pos.turn == Side.black,
        canPickUp: (_) => false,
        onTapSquare: (_) {},
        onMove: (_, __) {},
      ),
    );
  }
}
