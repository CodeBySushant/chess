import { ChessGame, GameOverError, IllegalMoveError } from './chess-game';

const play = (g: ChessGame, moves: string) => moves.split(' ').forEach((m) => g.moveUci(m));
const KNIGHT_SHUFFLE = 'g1f3 g8f6 f3g1 f6g8';

describe('ChessGame', () => {
  describe('legality', () => {
    it('starts with 20 legal moves, white to move', () => {
      const g = new ChessGame();
      expect(g.legalMoves()).toHaveLength(20);
      expect(g.turn).toBe('white');
    });

    it('rejects illegal and malformed moves without changing state', () => {
      const g = new ChessGame();
      const before = g.fen;
      expect(() => g.moveUci('e2e5')).toThrow(IllegalMoveError);
      expect(() => g.moveUci('e1e2')).toThrow(IllegalMoveError); // blocked
      expect(() => g.moveUci('zz99')).toThrow(IllegalMoveError);
      expect(g.fen).toBe(before);
    });

    it('rejects a move that leaves own king in check (pinned piece)', () => {
      // White knight e2 pinned by black rook e8 against king e1.
      const g = new ChessGame('4r1k1/8/8/8/8/8/4N3/4K3 w - - 0 1');
      expect(g.legalMoves('e2')).toEqual([]);
      expect(() => g.moveUci('e2c3')).toThrow(IllegalMoveError);
    });

    it('rejects an invalid FEN', () => {
      expect(() => new ChessGame('not a fen')).toThrow();
    });

    it('lists legal moves for one square', () => {
      expect(new ChessGame().legalMoves('g1').sort()).toEqual(['g1f3', 'g1h3']);
    });
  });

  describe('special moves', () => {
    it('castles kingside and queenside', () => {
      const g = new ChessGame('r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1');
      const w = g.moveUci('e1g1');
      expect(w.san).toBe('O-O');
      expect(w.flags.castle).toBe(true);
      const b = g.moveUci('e8c8');
      expect(b.san).toBe('O-O-O');
      expect(g.fen.split(' ')[0]).toBe('2kr3r/8/8/8/8/8/8/R4RK1');
    });

    it('forbids castling through check', () => {
      // Black rook on f8 attacks f1.
      const g = new ChessGame('5r1k/8/8/8/8/8/8/4K2R w K - 0 1');
      expect(g.legalMoves('e1')).not.toContain('e1g1');
    });

    it('captures en passant only immediately', () => {
      const g = new ChessGame();
      play(g, 'e2e4 a7a6 e4e5 d7d5');
      const ep = g.moveUci('e5d6');
      expect(ep.flags.enPassant).toBe(true);
      expect(g.fen.split(' ')[0]).toBe('rnbqkbnr/1pp1pppp/p2P4/8/8/8/PPPP1PPP/RNBQKBNR');

      const late = new ChessGame();
      play(late, 'e2e4 a7a6 e4e5 d7d5 g1f3 h7h6');
      expect(() => late.moveUci('e5d6')).toThrow(IllegalMoveError);
    });

    it('promotes, including under-promotion', () => {
      const q = new ChessGame('8/P7/8/8/8/8/8/2k4K w - - 0 1').moveUci('a7a8q');
      expect(q.san).toBe('a8=Q');
      expect(q.flags.promotion).toBe(true);
      const n = new ChessGame('8/P7/8/8/8/8/8/2k4K w - - 0 1').moveUci('a7a8n');
      expect(n.san).toBe('a8=N');
    });
  });

  describe('game end', () => {
    it("detects checkmate (Scholar's mate) and blocks further moves", () => {
      const g = new ChessGame();
      play(g, 'e2e4 e7e5 f1c4 b8c6 d1h5 g8f6 h5f7');
      expect(g.status()).toEqual({ state: 'checkmate', winner: 'white' });
      expect(() => g.moveUci('e8e7')).toThrow(GameOverError);
    });

    it('detects stalemate', () => {
      // Kf6-g6 leaves the h8 king with no legal move and not in check.
      const s = new ChessGame('7k/5Q2/5K2/8/8/8/8/8 w - - 0 1');
      s.moveUci('f6g6');
      expect(s.status()).toEqual({ state: 'draw', reason: 'stalemate' });
    });

    it('detects insufficient material (K+B vs K)', () => {
      const g = new ChessGame('8/8/8/8/8/8/2kb4/K7 b - - 0 1');
      expect(g.status()).toEqual({ state: 'draw', reason: 'insufficient_material' });
    });

    it('auto-draws threefold repetition under the automatic policy', () => {
      const g = new ChessGame();
      play(g, KNIGHT_SHUFFLE);
      expect(g.status().state).toBe('active'); // 2nd occurrence
      play(g, KNIGHT_SHUFFLE);
      expect(g.status()).toEqual({ state: 'draw', reason: 'threefold_repetition' });
    });

    it('auto-draws the 50-move rule under the automatic policy', () => {
      const g = new ChessGame('8/8/8/4k3/8/8/R7/4K3 w - - 99 80');
      g.moveUci('a2a3');
      expect(g.status()).toEqual({ state: 'draw', reason: 'fifty_move_rule' });
    });

    it('under claimable policy: threefold is claimable, fivefold ends the game', () => {
      const g = new ChessGame(undefined, 'claimable');
      play(g, `${KNIGHT_SHUFFLE} ${KNIGHT_SHUFFLE}`);
      expect(g.status().state).toBe('active');
      expect(g.claimableDraws()).toContain('threefold_repetition');
      play(g, `${KNIGHT_SHUFFLE} ${KNIGHT_SHUFFLE}`);
      expect(g.status()).toEqual({ state: 'draw', reason: 'fivefold_repetition' });
    });

    it('under claimable policy: 50-move claimable, 75-move ends the game', () => {
      const g = new ChessGame('8/8/8/4k3/8/8/R7/4K3 w - - 99 80', 'claimable');
      g.moveUci('a2a3');
      expect(g.status().state).toBe('active');
      expect(g.claimableDraws()).toContain('fifty_move_rule');

      const g75 = new ChessGame('8/8/8/4k3/8/8/R7/4K3 w - - 149 105', 'claimable');
      g75.moveUci('a2a3');
      expect(g75.status()).toEqual({ state: 'draw', reason: 'seventy_five_move_rule' });
    });

    it('a pawn move resets the 50-move clock', () => {
      const g = new ChessGame('8/8/8/4k3/8/8/P7/4K3 w - - 99 80');
      g.moveUci('a2a3');
      expect(g.status().state).toBe('active');
    });
  });

  describe('serialization', () => {
    it('rebuilds identical state from a stored UCI move list', () => {
      const moves = ['e2e4', 'c7c5', 'g1f3', 'd7d6'];
      const a = ChessGame.fromMoves(moves);
      const b = new ChessGame();
      moves.forEach((m) => b.moveUci(m));
      expect(a.fen).toBe(b.fen);
      expect(a.history()).toEqual(['e4', 'c5', 'Nf3', 'd6']);
    });

    it('exports PGN with headers and result', () => {
      const g = new ChessGame();
      play(g, 'f2f3 e7e5 g2g4 d8h4');
      const pgn = g.pgn({ White: 'alice', Black: 'bob', Result: '0-1' });
      expect(pgn).toContain('[White "alice"]');
      expect(pgn).toContain('1. f3 e5 2. g4 Qh4#');
      expect(g.status()).toEqual({ state: 'checkmate', winner: 'black' });
    });
  });
});
