// Validates content.mjs with chess.js and writes apps/mobile/assets/learn/learn.json.
// Run: npm install && node build_learn.mjs
import { Chess } from 'chess.js';
import { writeFileSync, mkdirSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { lessons, openings, endgames } from './content.mjs';

const here = dirname(fileURLToPath(import.meta.url));
const out = resolve(here, '../../apps/mobile/assets/learn/learn.json');
const errors = [];
const fail = (where, msg) => errors.push(`${where}: ${msg}`);

function load(fen, where) {
  // The side that just moved must not be left in check (some engines reject such FENs).
  const flipped = fen.split(' ');
  flipped[1] = flipped[1] === 'w' ? 'b' : 'w';
  flipped[3] = '-';
  try {
    if (new Chess(flipped.join(' ')).inCheck()) fail(where, `side not to move is in check: ${fen}`);
  } catch {
    /* reported below */
  }
  try {
    return new Chess(fen);
  } catch (e) {
    fail(where, `bad FEN ${fen} (${e.message})`);
    return null;
  }
}

function play(chess, uci, where) {
  const m = { from: uci.slice(0, 2), to: uci.slice(2, 4) };
  if (uci.length > 4) m.promotion = uci[4];
  try {
    return chess.move(m);
  } catch {
    fail(where, `illegal move ${uci} in ${chess.fen()}`);
    return null;
  }
}

const TOPICS = new Set(['tactics', 'openings', 'middlegame', 'endgame']);
const ids = new Set();
const lessonOut = [];

for (const l of lessons) {
  if (ids.has(l.id)) fail(l.id, 'duplicate id');
  ids.add(l.id);
  if (!TOPICS.has(l.topic)) fail(l.id, `unknown topic ${l.topic}`);
  let fen = null;
  const steps = [];
  l.steps.forEach((s, si) => {
    const where = `${l.id}#${si + 1}`;
    const start = s.fen ?? fen;
    if (!start) return fail(where, 'no fen and nothing to continue from');
    const chess = load(start, where);
    if (!chess) return;
    const sans = [];
    s.moves.forEach((spec, i) => {
      const options = spec.split('|');
      // Alternatives are only allowed for the player's final move.
      if (options.length > 1 && (i % 2 !== 0 || i !== s.moves.length - 1)) fail(where, `alternatives only allowed on the last player move (${spec})`);
      for (const alt of options.slice(1)) {
        const probe = new Chess(chess.fen());
        play(probe, alt, `${where} alt`);
      }
      const mv = play(chess, options[0], where);
      if (!mv) return;
      sans.push(mv.san);
      for (const c of (s.checks ?? []).filter((c) => c.after === i)) {
        if (c.check && !chess.inCheck()) fail(where, `expected check after ${spec}`);
        if (c.mate && !chess.isCheckmate()) fail(where, `expected mate after ${spec}`);
        if (c.attacks) {
          const color = mv.color;
          for (const sq of c.attacks) {
            if (!chess.attackers(sq, color).includes(mv.to)) fail(where, `${mv.san} should attack ${sq}`);
          }
        }
      }
    });
    steps.push({ text: s.text, fen: start, moves: s.moves, san: sans, done: s.done ?? null });
    fen = chess.fen();
  });
  lessonOut.push({ id: l.id, topic: l.topic, title: l.title, summary: l.summary, steps });
}

const openingOut = [];
for (const o of openings) {
  if (ids.has(o.id)) fail(o.id, 'duplicate id');
  ids.add(o.id);
  if (!['w', 'b'].includes(o.side)) fail(o.id, 'side must be w or b');
  const chess = new Chess();
  const san = [];
  for (const m of o.moves) {
    const mv = play(chess, m, o.id);
    if (!mv) break;
    san.push(mv.san);
  }
  // The line should end on the player's move.
  const lastMover = o.moves.length % 2 === 1 ? 'w' : 'b';
  if (lastMover !== o.side) fail(o.id, 'line should end with a move by the practising side');
  openingOut.push({ ...o, san });
}

const endgameOut = [];
for (const e of endgames) {
  if (ids.has(e.id)) fail(e.id, 'duplicate id');
  ids.add(e.id);
  const chess = load(e.fen, e.id);
  if (!chess) continue;
  if (!['mate', 'promote'].includes(e.goal)) fail(e.id, `unknown goal ${e.goal}`);
  if (chess.isGameOver()) fail(e.id, 'position is already over');
  endgameOut.push(e);
}

if (errors.length) {
  console.error(`${errors.length} problem(s):\n` + errors.map((e) => `  - ${e}`).join('\n'));
  process.exit(1);
}

mkdirSync(dirname(out), { recursive: true });
writeFileSync(out, JSON.stringify({ version: 1, lessons: lessonOut, openings: openingOut, endgames: endgameOut }));
console.log(`OK: ${lessonOut.length} lessons (${lessonOut.reduce((n, l) => n + l.steps.length, 0)} steps), ${openingOut.length} openings, ${endgameOut.length} endgames -> ${out}`);
