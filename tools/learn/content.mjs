// Learn content for Kingside. Every position and move is checked by build_learn.mjs.
//
// Lesson step:
//   text   what to explain before the player moves
//   fen    starting position (omit to continue from the previous step)
//   moves  UCI line. The side to move at the start is the player; their moves are
//          at even indexes, the scripted replies at odd ones. Empty = read-only step.
//   done   shown after the step is completed
//   checks build-time assertions: { after, check | mate | attacks: [squares] }
//          (`after` is the move index; `attacks` = the piece that just moved hits these squares)

const START = 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';

export const lessons = [
  // ── Tactics ──────────────────────────────────────────────────────────────
  {
    id: 'forks',
    topic: 'tactics',
    title: 'Forks',
    summary: 'One piece attacks two targets at once.',
    steps: [
      {
        text: 'A fork is a single move that attacks two pieces at the same time. Your opponent can only save one. Knights are the best forkers. Jump your knight to c7: it checks the king and attacks the rook.',
        fen: 'r3k3/8/8/1N6/8/8/8/4K3 w - - 0 1',
        moves: ['b5c7', 'e8e7', 'c7a8'],
        checks: [{ after: 0, check: true, attacks: ['e8', 'a8'] }],
        done: 'The king had to move, and the rook fell. That is a royal fork.',
      },
      {
        text: 'Pawns fork too. Push the d-pawn so it attacks the knight and the bishop together.',
        fen: '6k1/8/2n1b3/8/3P4/8/8/6K1 w - - 0 1',
        moves: ['d4d5'],
        checks: [{ after: 0, attacks: ['c6', 'e6'] }],
        done: 'Both pieces are attacked by a humble pawn. Black will lose one of them.',
      },
      {
        text: 'The queen can fork along lines. Find the queen move that checks the king and attacks the loose rook on b7.',
        fen: '6k1/1r4pp/8/8/8/8/6PP/3Q2K1 w - - 0 1',
        moves: ['d1d5', 'g8h8', 'd5b7'],
        checks: [{ after: 0, check: true, attacks: ['g8', 'b7'] }],
        done: 'Check first, capture second. Always look for checks that also attack something.',
      },
    ],
  },
  {
    id: 'pins-skewers',
    topic: 'tactics',
    title: 'Pins and Skewers',
    summary: 'Line attacks with bishops, rooks and queens.',
    steps: [
      {
        text: 'A pin attacks a piece that cannot move without exposing something more valuable behind it. Put your bishop on b5 to pin the knight to the black king.',
        fen: '4k3/8/2n5/8/8/8/8/4KB2 w - - 0 1',
        moves: ['f1b5'],
        checks: [{ after: 0, attacks: ['c6'] }],
        done: 'The knight is pinned. Moving it would leave the king in check, which is illegal.',
      },
      {
        text: 'A pinned piece is a sitting target. Attack the pinned knight with your pawn.',
        fen: '4k3/8/2n5/1B6/3P4/8/8/4K3 w - - 0 1',
        moves: ['d4d5'],
        checks: [{ after: 0, attacks: ['c6'] }],
        done: 'The knight cannot run away, so Black loses it.',
      },
      {
        text: 'A skewer is a pin in reverse: the valuable piece is in front. Check the king along the e-file so that the queen behind it is exposed.',
        fen: '4q3/8/4k3/8/8/8/8/K6R w - - 0 1',
        moves: ['h1e1', 'e6d6', 'e1e8'],
        checks: [{ after: 0, check: true }],
        done: 'The king had to step aside, and the queen behind it was lost.',
      },
    ],
  },
  {
    id: 'discovered',
    topic: 'tactics',
    title: 'Discovered Attacks',
    summary: 'Move one piece to unleash another.',
    steps: [
      {
        text: 'When a piece moves out of the way, the piece behind it can attack. Your rook is aiming at the black king, blocked by your knight. Move the knight so it attacks the queen: the rook gives check at the same time.',
        fen: '4k3/8/8/8/2q1N3/8/8/4R1K1 w - - 0 1',
        moves: ['e4d2', 'e8d7', 'd2c4'],
        checks: [{ after: 0, check: true, attacks: ['c4'] }],
        done: 'Discovered check: Black had to deal with the check, so the queen was lost.',
      },
    ],
  },
  {
    id: 'mating-patterns',
    topic: 'tactics',
    title: 'Checkmate Patterns',
    summary: 'Back-rank mate and smothered mate.',
    steps: [
      {
        text: "Back-rank mate: the king is trapped behind its own pawns. Deliver mate on the back rank with your rook.",
        fen: '6k1/5ppp/8/8/8/8/5PPP/3R2K1 w - - 0 1',
        moves: ['d1d8'],
        checks: [{ after: 0, mate: true }],
        done: "Checkmate. Giving your king an escape square (luft) with a pawn move prevents this.",
      },
      {
        text: 'Smothered mate: the king is boxed in by its own pieces, and only a knight can reach it. Find the knight mate.',
        fen: '6rk/6pp/8/6N1/8/8/8/6K1 w - - 0 1',
        moves: ['g5f7'],
        checks: [{ after: 0, mate: true }],
        done: 'Checkmate. The king was surrounded by its own rook and pawns.',
      },
    ],
  },

  // ── Openings ─────────────────────────────────────────────────────────────
  {
    id: 'opening-principles',
    topic: 'openings',
    title: 'Opening Principles',
    summary: 'Centre, development, king safety.',
    steps: [
      {
        text: 'Start by taking the centre. Push your king pawn two squares.',
        fen: START,
        moves: ['e2e4', 'e7e5'],
        done: 'Your pawn controls d5 and f5 and opens lines for your queen and bishop.',
      },
      {
        text: 'Develop knights before bishops. Bring your king knight out, attacking the e5 pawn.',
        moves: ['g1f3', 'b8c6'],
        done: 'Developing with a threat makes your opponent react.',
      },
      {
        text: 'Now develop your bishop to an active square where it eyes f7, the weakest point near the black king.',
        moves: ['f1c4', 'f8c5'],
        done: 'Two pieces developed, and your king is ready to castle.',
      },
      {
        text: 'Castle early to tuck your king away and connect your rooks.',
        moves: ['e1g1'],
        done: 'Centre, development, king safety: the three opening goals.',
      },
    ],
  },

  // ── Middlegame ───────────────────────────────────────────────────────────
  {
    id: 'open-files',
    topic: 'middlegame',
    title: 'Rooks on Open Files',
    summary: 'Rooks belong on files without pawns.',
    steps: [
      {
        text: 'An open file has no pawns on it. Rooks are strongest there because they can reach deep into the enemy camp. Move a rook to the open d-file.',
        fen: 'r4rk1/pp3ppp/8/8/8/8/PP3PPP/R4RK1 w - - 0 1',
        moves: ['f1d1|a1d1'],
        done: 'Your rook now controls the whole d-file and may invade on d7.',
      },
    ],
  },
  {
    id: 'outposts',
    topic: 'middlegame',
    title: 'Knight Outposts',
    summary: 'A square no enemy pawn can attack.',
    steps: [
      {
        text: 'Black has no c- or e-pawns left, so no black pawn can ever attack d5. A knight there, protected by your e4 pawn, is very hard to remove. Put your knight on d5.',
        fen: '6k1/pp3ppp/3p4/8/4P3/2N5/PP3PPP/6K1 w - - 0 1',
        moves: ['c3d5'],
        done: 'A centralised knight on an outpost often outplays a bishop.',
      },
    ],
  },
  {
    id: 'fianchetto',
    topic: 'middlegame',
    title: 'The Long Diagonal',
    summary: 'Fianchetto your bishop.',
    steps: [
      {
        text: 'With the g-pawn moved to g3, your bishop can sit on g2 and look down the long diagonal toward a8. Fianchetto the bishop.',
        fen: 'rnbqk2r/pppp1ppp/5n2/4p3/1bP5/2N3P1/PP1PPP1P/R1BQKBNR w KQkq - 0 1',
        moves: ['f1g2'],
        done: 'The bishop now presses on the centre and the queenside from a safe square.',
      },
    ],
  },

  // ── Endgame ──────────────────────────────────────────────────────────────
  {
    id: 'king-pawn',
    topic: 'endgame',
    title: 'King and Pawn',
    summary: 'Escort your pawn with the king.',
    steps: [
      {
        text: 'Your king is on the sixth rank in front of its pawn. That wins whoever is to move (except with a rook pawn). Step your king to the side to make room for the pawn.',
        fen: '4k3/8/4K3/4P3/8/8/8/8 w - - 0 1',
        moves: ['e6d6', 'e8d8', 'e5e6', 'd8e8', 'e6e7', 'e8f7', 'd6d7'],
        done: 'The pawn reaches e8 next move. King in front of the pawn is the key idea.',
      },
      {
        text: 'The rule of the square: if the enemy king cannot step into the square between your pawn and its promotion square, the pawn simply runs. Push your pawn.',
        fen: '8/8/8/8/P7/8/6k1/K7 w - - 0 1',
        moves: ['a4a5'],
        done: 'The black king is too far away to catch the pawn.',
      },
    ],
  },
];

// Opening lines for the trainer. `side` is the side the player practises.
export const openings = [
  {
    id: 'italian',
    name: 'Italian Game',
    side: 'w',
    family: 'Open game',
    description: 'Quick development and pressure on f7 (Giuoco Piano with c3 and d4).',
    moves: ['e2e4', 'e7e5', 'g1f3', 'b8c6', 'f1c4', 'f8c5', 'c2c3', 'g8f6', 'd2d4'],
  },
  {
    id: 'ruy-lopez',
    name: 'Ruy Lopez',
    side: 'w',
    family: 'Open game',
    description: 'The Spanish: pressure on the e5 defender, Closed main line.',
    moves: ['e2e4', 'e7e5', 'g1f3', 'b8c6', 'f1b5', 'a7a6', 'b5a4', 'g8f6', 'e1g1', 'f8e7', 'f1e1', 'b7b5', 'a4b3', 'd7d6', 'c2c3', 'e8g8', 'h2h3'],
  },
  {
    id: 'scotch',
    name: 'Scotch Game',
    side: 'w',
    family: 'Open game',
    description: 'Open the centre at once with d4 (Mieses Variation).',
    moves: ['e2e4', 'e7e5', 'g1f3', 'b8c6', 'd2d4', 'e5d4', 'f3d4', 'g8f6', 'd4c6', 'b7c6', 'e4e5', 'd8e7', 'd1e2', 'f6d5', 'c2c4'],
  },
  {
    id: 'qgd',
    name: "Queen's Gambit Declined",
    side: 'w',
    family: 'Closed game',
    description: 'Classical play for the centre with c4 and Bg5.',
    moves: ['d2d4', 'd7d5', 'c2c4', 'e7e6', 'b1c3', 'g8f6', 'c1g5', 'f8e7', 'e2e3', 'e8g8', 'g1f3'],
  },
  {
    id: 'london',
    name: 'London System',
    side: 'w',
    family: 'Closed game',
    description: 'A solid setup with an early Bf4 that works against almost anything.',
    moves: ['d2d4', 'd7d5', 'g1f3', 'g8f6', 'c1f4', 'e7e6', 'e2e3', 'c7c5', 'c2c3', 'b8c6', 'b1d2'],
  },
  {
    id: 'english',
    name: 'English Opening',
    side: 'w',
    family: 'Flank opening',
    description: 'A reversed Sicilian with a fianchettoed bishop.',
    moves: ['c2c4', 'e7e5', 'b1c3', 'g8f6', 'g1f3', 'b8c6', 'g2g3', 'd7d5', 'c4d5', 'f6d5', 'f1g2'],
  },
  {
    id: 'najdorf',
    name: 'Sicilian Najdorf',
    side: 'b',
    family: 'Sicilian',
    description: "Black's sharpest answer to 1.e4, with the flexible ...a6.",
    moves: ['e2e4', 'c7c5', 'g1f3', 'd7d6', 'd2d4', 'c5d4', 'f3d4', 'g8f6', 'b1c3', 'a7a6'],
  },
  {
    id: 'french',
    name: 'French Defense',
    side: 'b',
    family: 'Semi-open game',
    description: 'A solid pawn chain; Classical Variation with ...Nfd7.',
    moves: ['e2e4', 'e7e6', 'd2d4', 'd7d5', 'b1c3', 'g8f6', 'c1g5', 'f8e7', 'e4e5', 'f6d7'],
  },
  {
    id: 'caro-kann',
    name: 'Caro-Kann Defense',
    side: 'b',
    family: 'Semi-open game',
    description: 'Sound structure and an active light-squared bishop.',
    moves: ['e2e4', 'c7c6', 'd2d4', 'd7d5', 'b1c3', 'd5e4', 'c3e4', 'c8f5', 'e4g3', 'f5g6'],
  },
  {
    id: 'scandinavian',
    name: 'Scandinavian Defense',
    side: 'b',
    family: 'Semi-open game',
    description: 'Challenge e4 at once, then tuck the queen on a5.',
    moves: ['e2e4', 'd7d5', 'e4d5', 'd8d5', 'b1c3', 'd5a5', 'd2d4', 'g8f6', 'g1f3', 'c7c6'],
  },
  {
    id: 'kings-indian',
    name: "King's Indian Defense",
    side: 'b',
    family: 'Indian defence',
    description: 'Let White build a centre, then strike with ...e5.',
    moves: ['d2d4', 'g8f6', 'c2c4', 'g7g6', 'b1c3', 'f8g7', 'e2e4', 'd7d6', 'g1f3', 'e8g8', 'f1e2', 'e7e5'],
  },
  {
    id: 'slav',
    name: 'Slav Defense',
    side: 'b',
    family: 'Closed game',
    description: 'Support d5 with ...c6 and develop the bishop outside the chain.',
    moves: ['d2d4', 'd7d5', 'c2c4', 'c7c6', 'g1f3', 'g8f6', 'b1c3', 'd5c4', 'a2a4', 'c8f5'],
  },
];

// Endgame drills played against the engine.
//   goal: 'mate' (checkmate the defender) or 'promote' (promote and keep the new piece)
//   maxMoves: your moves allowed before the drill counts as failed
export const endgames = [
  {
    id: 'kqk',
    title: 'Queen Checkmate',
    level: 'Basic',
    goal: 'mate',
    maxMoves: 30,
    fen: '8/8/8/4k3/8/8/8/3QK3 w - - 0 1',
    description: 'Use the queen to box the king in, bring your own king up, then mate. Watch out for stalemate.',
  },
  {
    id: 'krrk',
    title: 'Two Rook Ladder',
    level: 'Basic',
    goal: 'mate',
    maxMoves: 20,
    fen: '8/8/3k4/8/8/8/8/R3K2R w - - 0 1',
    description: 'The rooks take turns cutting off rank after rank until the king is pushed to the edge.',
  },
  {
    id: 'krk',
    title: 'Rook Checkmate',
    level: 'Intermediate',
    goal: 'mate',
    maxMoves: 40,
    fen: '8/8/8/4k3/8/8/8/R3K3 w - - 0 1',
    description: 'Cut the king off with the rook, use your king to take the opposition, and drive it to the edge.',
  },
  {
    id: 'kpk',
    title: 'Promote the Pawn',
    level: 'Intermediate',
    goal: 'promote',
    maxMoves: 15,
    fen: '4k3/8/4K3/4P3/8/8/8/8 w - - 0 1',
    description: 'King in front of the pawn on the sixth rank wins. Escort the pawn and promote it safely.',
  },
  {
    id: 'kppk',
    title: 'Two Connected Pawns',
    level: 'Intermediate',
    goal: 'promote',
    maxMoves: 25,
    fen: '8/8/8/3k4/8/8/3PP3/4K3 w - - 0 1',
    description: 'Connected pawns protect each other. Advance them with your king nearby and promote one.',
  },
  {
    id: 'lucena',
    title: 'Lucena Position',
    level: 'Advanced',
    goal: 'promote',
    maxMoves: 20,
    fen: '1K6/1P1k4/8/8/8/8/r7/2R5 w - - 0 1',
    description: 'Cut the king off with a check on the d-file, then "build a bridge" with your rook on the fourth rank to shield your king from checks.',
  },
];
