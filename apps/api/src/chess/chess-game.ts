import { Chess, Move } from 'chess.js';

/**
 * Server-authoritative chess position, built on chess.js (BSD-2-Clause) for move legality.
 * This adds what chess.js doesn't model: FIDE 75-move and fivefold-repetition automatic draws,
 * and a configurable draw policy.
 *
 *  - 'automatic' (online default, like most platforms): threefold & 50-move end the game at once.
 *  - 'claimable' (FIDE OTB): threefold & 50-move are only claimable; 75-move & fivefold end it.
 */
export type DrawPolicy = 'automatic' | 'claimable';

export type GameStatus =
  | { state: 'active' }
  | { state: 'checkmate'; winner: Color }
  | {
      state: 'draw';
      reason:
        | 'stalemate'
        | 'insufficient_material'
        | 'threefold_repetition'
        | 'fifty_move_rule'
        | 'fivefold_repetition'
        | 'seventy_five_move_rule';
    };

export type Color = 'white' | 'black';

export interface MoveInput {
  from: string;
  to: string;
  promotion?: 'q' | 'r' | 'b' | 'n';
}

export interface AppliedMove {
  san: string;
  uci: string;
  fen: string;
  flags: { capture: boolean; castle: boolean; enPassant: boolean; promotion: boolean };
}

export class IllegalMoveError extends Error {
  constructor(move: string) {
    super(`Illegal move: ${move}`);
    this.name = 'IllegalMoveError';
  }
}

export class GameOverError extends Error {
  constructor() {
    super('Game is already over');
    this.name = 'GameOverError';
  }
}

const UCI_RE = /^([a-h][1-8])([a-h][1-8])([qrbn])?$/;

export class ChessGame {
  private readonly chess: Chess;
  private readonly positionCounts = new Map<string, number>();

  constructor(
    fen?: string,
    private readonly policy: DrawPolicy = 'automatic',
  ) {
    this.chess = new Chess(fen); // throws on invalid FEN
    this.countPosition();
  }

  /** Replays a UCI move list from a starting FEN (used to rebuild state from storage). */
  static fromMoves(uciMoves: string[], fen?: string, policy: DrawPolicy = 'automatic'): ChessGame {
    const g = new ChessGame(fen, policy);
    for (const m of uciMoves) g.moveUci(m);
    return g;
  }

  get fen(): string {
    return this.chess.fen();
  }

  get turn(): Color {
    return this.chess.turn() === 'w' ? 'white' : 'black';
  }

  get inCheck(): boolean {
    return this.chess.inCheck();
  }

  /** Legal moves in UCI, optionally from one square (for highlight requests). */
  legalMoves(square?: string): string[] {
    const moves = square
      ? this.chess.moves({ square: square as never, verbose: true })
      : this.chess.moves({ verbose: true });
    return moves.map(toUci);
  }

  moveUci(uci: string): AppliedMove {
    const m = UCI_RE.exec(uci);
    if (!m) throw new IllegalMoveError(uci);
    return this.move({ from: m[1], to: m[2], promotion: m[3] as MoveInput['promotion'] });
  }

  move(input: MoveInput): AppliedMove {
    if (this.status().state !== 'active') throw new GameOverError();
    let mv: Move;
    try {
      mv = this.chess.move({ from: input.from, to: input.to, promotion: input.promotion });
    } catch {
      throw new IllegalMoveError(`${input.from}${input.to}${input.promotion ?? ''}`);
    }
    this.countPosition();
    return {
      san: mv.san,
      uci: toUci(mv),
      fen: mv.after,
      flags: {
        capture: mv.isCapture(),
        castle: mv.isKingsideCastle() || mv.isQueensideCastle(),
        enPassant: mv.isEnPassant(),
        promotion: mv.isPromotion(),
      },
    };
  }

  /** Draws a player may claim (only meaningful under the 'claimable' policy). */
  claimableDraws(): Array<'threefold_repetition' | 'fifty_move_rule'> {
    const out: Array<'threefold_repetition' | 'fifty_move_rule'> = [];
    if (this.repetitions() >= 3) out.push('threefold_repetition');
    if (this.halfmoveClock() >= 100) out.push('fifty_move_rule');
    return out;
  }

  status(): GameStatus {
    const c = this.chess;
    if (c.isCheckmate())
      return { state: 'checkmate', winner: c.turn() === 'w' ? 'black' : 'white' };
    if (c.isStalemate()) return { state: 'draw', reason: 'stalemate' };
    if (c.isInsufficientMaterial()) return { state: 'draw', reason: 'insufficient_material' };

    const reps = this.repetitions();
    const clock = this.halfmoveClock();
    if (reps >= 5) return { state: 'draw', reason: 'fivefold_repetition' };
    if (clock >= 150) return { state: 'draw', reason: 'seventy_five_move_rule' };
    if (this.policy === 'automatic') {
      if (reps >= 3) return { state: 'draw', reason: 'threefold_repetition' };
      if (clock >= 100) return { state: 'draw', reason: 'fifty_move_rule' };
    }
    return { state: 'active' };
  }

  pgn(headers: Record<string, string> = {}): string {
    for (const [k, v] of Object.entries(headers)) this.chess.setHeader(k, v);
    return this.chess.pgn();
  }

  history(): string[] {
    return this.chess.history();
  }

  private halfmoveClock(): number {
    return Number(this.chess.fen().split(' ')[4]);
  }

  private positionKey(): string {
    // board, side to move, castling, en-passant (chess.js emits ep only when capturable).
    return this.chess.fen().split(' ').slice(0, 4).join(' ');
  }

  private repetitions(): number {
    return this.positionCounts.get(this.positionKey()) ?? 0;
  }

  private countPosition(): void {
    const k = this.positionKey();
    this.positionCounts.set(k, (this.positionCounts.get(k) ?? 0) + 1);
  }
}

function toUci(m: Move): string {
  return `${m.from}${m.to}${m.promotion ?? ''}`;
}
