import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../chess/chess_position.dart';
import '../../core/theme/tokens.dart';
import '../board/chess_board.dart';
import '../settings/settings_controller.dart';
import 'game_controller.dart';

/// Hosts one game. The launch is injected into a nested scope so each game gets its own controller.
class GameScreen extends StatelessWidget {
  const GameScreen({super.key, required this.config, this.resume});
  final GameConfig config;
  final SavedGame? resume;

  @override
  Widget build(BuildContext context) => ProviderScope(
        overrides: [gameLaunchProvider.overrideWithValue(GameLaunch(config, resume: resume))],
        child: const _GameView(),
      );
}

class _GameView extends ConsumerStatefulWidget {
  const _GameView();

  @override
  ConsumerState<_GameView> createState() => _GameViewState();
}

class _GameViewState extends ConsumerState<_GameView> {
  bool _resultShown = false;
  late final AppLifecycleListener _lifecycle;

  GameController get _ctrl => ref.read(gameControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () => _ctrl.pause(),
      onShow: () => _ctrl.resume(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _onMove(String from, String to) async {
    String? promo;
    if (_ctrl.needsPromotion(from, to)) {
      promo = await _pickPromotion(ref.read(gameControllerProvider).turn);
      if (promo == null) return; // cancelled
    }
    _ctrl.playMove(from, to, promotion: promo);
  }

  Future<String?> _pickPromotion(Side side) {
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

  void _showResult(GameResult r) {
    final cfg = _ctrl.config;
    final String title;
    if (r.winner == null) {
      title = 'Draw';
    } else if (cfg.mode == GameMode.vsComputer) {
      title = r.winner == cfg.playerSide ? 'You won' : 'You lost';
    } else {
      title = r.winner == Side.white ? 'White wins' : 'Black wins';
    }
    final reason = switch (r.reason) {
      EndReason.checkmate => 'by checkmate',
      EndReason.resignation => 'by resignation',
      EndReason.timeout => r.winner == null ? 'timeout vs insufficient material' : 'on time',
      EndReason.stalemate => 'by stalemate',
      EndReason.insufficientMaterial => 'insufficient material',
      EndReason.threefold => 'threefold repetition',
      EndReason.fiftyMove => '50-move rule',
    };

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title, textAlign: TextAlign.center),
        content: Text('${r.score} · $reason', textAlign: TextAlign.center),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _copyPgn();
            },
            child: const Text('Copy PGN'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              _resultShown = false;
              _ctrl.restart();
            },
            child: const Text('Rematch'),
          ),
        ],
      ),
    );
  }

  Future<void> _copyPgn() async {
    await Clipboard.setData(ClipboardData(text: _ctrl.pgn()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('PGN copied')));
  }

  Future<void> _confirmResign() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Resign this game?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Theme.of(ctx).colorScheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Resign'),
          ),
        ],
      ),
    );
    if (ok == true) _ctrl.resign();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(gameControllerProvider);
    final settings = ref.watch(settingsProvider);
    final ctrl = _ctrl;
    final cfg = ctrl.config;

    ref.listen(gameControllerProvider.select((v) => v.result), (prev, next) {
      if (next != null && !_resultShown) {
        _resultShown = true;
        Future<void>.delayed(const Duration(milliseconds: 350), () {
          if (mounted) _showResult(next);
        });
      }
      if (next == null) _resultShown = false;
    });

    final bottomSide = s.flipped ? Side.black : Side.white;
    String nameFor(Side side) {
      if (cfg.mode == GameMode.passAndPlay) return side == Side.white ? 'White' : 'Black';
      return side == cfg.playerSide ? 'You' : 'Kingside Engine · ${ctrl.level.name}';
    }

    final tc = cfg.timeControl;
    final title = cfg.mode == GameMode.vsComputer ? 'Play Computer' : 'Pass & Play';

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) ctrl.persist();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(tc == null ? title : '$title · ${tc.label}'),
          actions: [
            IconButton(tooltip: 'Flip board', icon: const Icon(Icons.swap_vert), onPressed: ctrl.flip),
            IconButton(tooltip: 'Copy PGN', icon: const Icon(Icons.content_copy_outlined), onPressed: _copyPgn),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                children: [
                  _PlayerStrip(
                    name: nameFor(bottomSide.opposite),
                    side: bottomSide.opposite,
                    active: s.turn == bottomSide.opposite && !s.isOver,
                    thinking: s.engineThinking && s.turn == bottomSide.opposite,
                    clock: ctrl.clock,
                  ),
                  ChessBoard(
                    pieces: s.pieces,
                    theme: settings.boardTheme,
                    showCoordinates: settings.coordinates,
                    showLegalHints: settings.legalHints,
                    flipped: s.flipped,
                    selected: s.selected,
                    targets: s.targets,
                    lastMove: s.lastMove,
                    checkSquare: s.checkSquare,
                    canPickUp: ctrl.canMoveSide,
                    onTapSquare: ctrl.tapSquare,
                    onMove: _onMove,
                  ),
                  _PlayerStrip(
                    name: nameFor(bottomSide),
                    side: bottomSide,
                    active: s.turn == bottomSide && !s.isOver,
                    thinking: s.engineThinking && s.turn == bottomSide,
                    clock: ctrl.clock,
                  ),
                  const SizedBox(height: KSpace.sm),
                  _MoveList(sanMoves: s.sanMoves),
                  const Spacer(),
                  _Controls(
                    onTakeBack: ctrl.canTakeBack ? ctrl.takeBack : null,
                    showTakeBack: !ctrl.isTimed,
                    onResign: s.isOver ? null : _confirmResign,
                    onNewGame: s.isOver ? ctrl.restart : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PlayerStrip extends StatelessWidget {
  const _PlayerStrip({
    required this.name,
    required this.side,
    required this.active,
    required this.thinking,
    required this.clock,
  });
  final String name;
  final Side side;
  final bool active;
  final bool thinking;
  final ValueNotifier<ClockState?> clock;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: KSpace.lg, vertical: KSpace.md),
      child: Row(
        children: [
          AnimatedContainer(
            duration: KMotion.medium,
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: side == Side.white ? Colors.white : const Color(0xFF1A1A1A),
              border: Border.all(color: active ? scheme.primary : scheme.outline, width: active ? 3 : 1),
            ),
          ),
          const SizedBox(width: KSpace.md),
          Expanded(
            child: Text(name, style: Theme.of(context).textTheme.titleMedium, overflow: TextOverflow.ellipsis),
          ),
          if (thinking) ...[
            SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: scheme.primary)),
            const SizedBox(width: KSpace.sm),
          ],
          ValueListenableBuilder<ClockState?>(
            valueListenable: clock,
            builder: (context, c, _) => c == null ? const SizedBox.shrink() : _ClockFace(side: side, clock: c),
          ),
        ],
      ),
    );
  }
}

class _ClockFace extends StatelessWidget {
  const _ClockFace({required this.side, required this.clock});
  final Side side;
  final ClockState clock;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ms = clock.of(side);
    final running = clock.running == side;
    final low = ms < 10000;
    final bg = running ? (low ? scheme.error : scheme.primary) : scheme.surfaceContainerHigh;
    final fg = running ? Colors.white : (low ? scheme.error : scheme.onSurface);
    return Semantics(
      label: '${side.name} clock ${formatClock(ms)}',
      child: AnimatedContainer(
        duration: KMotion.fast,
        padding: const EdgeInsets.symmetric(horizontal: KSpace.md, vertical: KSpace.xs + 2),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(KRadius.sm)),
        child: Text(
          formatClock(ms),
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: fg,
                fontFeatures: const [FontFeature.tabularFigures()],
                fontWeight: FontWeight.w700,
              ),
        ),
      ),
    );
  }
}

class _MoveList extends StatefulWidget {
  const _MoveList({required this.sanMoves});
  final List<String> sanMoves;

  @override
  State<_MoveList> createState() => _MoveListState();
}

class _MoveListState extends State<_MoveList> {
  final _scroll = ScrollController();

  @override
  void didUpdateWidget(covariant _MoveList old) {
    super.didUpdateWidget(old);
    if (widget.sanMoves.length != old.sanMoves.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.animateTo(_scroll.position.maxScrollExtent, duration: KMotion.medium, curve: KMotion.curve);
        }
      });
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final moves = widget.sanMoves;
    if (moves.isEmpty) {
      return SizedBox(
        height: 36,
        child: Center(child: Text('Make your first move', style: t.bodySmall)),
      );
    }
    return SizedBox(
      height: 36,
      child: ListView.builder(
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: KSpace.lg),
        itemCount: (moves.length + 1) ~/ 2,
        itemBuilder: (_, i) {
          final w = moves[i * 2];
          final b = i * 2 + 1 < moves.length ? moves[i * 2 + 1] : '';
          return Padding(
            padding: const EdgeInsets.only(right: KSpace.md),
            child: Center(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: '${i + 1}. ', style: t.bodyMedium?.copyWith(color: muted)),
                    TextSpan(text: '$w $b', style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({this.onTakeBack, required this.showTakeBack, this.onResign, this.onNewGame});
  final VoidCallback? onTakeBack;
  final bool showTakeBack;
  final VoidCallback? onResign;
  final VoidCallback? onNewGame;

  @override
  Widget build(BuildContext context) {
    final primary = onNewGame != null
        ? FilledButton.icon(onPressed: onNewGame, icon: const Icon(Icons.replay), label: const Text('New game'))
        : OutlinedButton.icon(onPressed: onResign, icon: const Icon(Icons.flag_outlined), label: const Text('Resign'));
    return Padding(
      padding: const EdgeInsets.all(KSpace.lg),
      child: Row(
        children: [
          if (showTakeBack) ...[
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onTakeBack,
                icon: const Icon(Icons.undo),
                label: const Text('Take back'),
              ),
            ),
            const SizedBox(width: KSpace.md),
          ],
          Expanded(child: primary),
        ],
      ),
    );
  }
}
