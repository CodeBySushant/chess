// Builds apps/mobile/assets/puzzles/puzzles.json from the Lichess puzzle database (CC0).
//
//   cd tools/puzzles && npm ci && npm run build
//
// Streams https://database.lichess.org/lichess_db_puzzle.csv.zst, keeps well-rated, popular
// puzzles spread evenly across rating bands, validates every move with chess.js, and stops
// downloading as soon as every band is full (usually after a small fraction of the file).
//
// Options (env vars):
//   PUZZLE_URL       source (default: Lichess). A local path also works.
//   PER_BAND         puzzles per 100-point rating band (default 120)
//   OUT              output path (default ../../apps/mobile/assets/puzzles/puzzles.json)

import { createReadStream, writeFileSync, mkdirSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { Decompress } from 'fzstd';
import { Chess } from 'chess.js';

const here = dirname(fileURLToPath(import.meta.url));
const URL_ = process.env.PUZZLE_URL ?? 'https://database.lichess.org/lichess_db_puzzle.csv.zst';
const PER_BAND = Number(process.env.PER_BAND ?? 120);
const OUT = resolve(here, process.env.OUT ?? '../../apps/mobile/assets/puzzles/puzzles.json');

const MIN_RATING = 400;
const MAX_RATING = 2700; // exclusive
const BAND = 100;
const bands = new Map(); // band start -> puzzles
for (let r = MIN_RATING; r < MAX_RATING; r += BAND) bands.set(r, []);

const stats = { rows: 0, kept: 0, rejectedQuality: 0, rejectedIllegal: 0 };

/** Returns null if the puzzle should be skipped. */
export function pickRow(cols) {
  // PuzzleId,FEN,Moves,Rating,RatingDeviation,Popularity,NbPlays,Themes,GameUrl,OpeningTags[,DailyDate]
  const [id, fen, moves, rating, rd, popularity, plays, themes] = cols;
  const r = Number(rating);
  if (!(r >= MIN_RATING && r < MAX_RATING)) return null;
  if (Number(rd) > 80 || Number(popularity) < 85 || Number(plays) < 500) return { reject: 'quality' };
  const uci = moves.split(' ');
  if (uci.length < 2 || uci.length > 10) return { reject: 'quality' };
  if (!validate(fen, uci)) return { reject: 'illegal' };
  return { band: Math.floor((r - MIN_RATING) / BAND) * BAND + MIN_RATING, puzzle: [id, fen, moves, r, themes] };
}

/** Every move must be legal in sequence. */
export function validate(fen, uci) {
  try {
    const c = new Chess(fen);
    for (const m of uci) {
      c.move({ from: m.slice(0, 2), to: m.slice(2, 4), promotion: m[4] });
    }
    return true;
  } catch {
    return false;
  }
}

function full() {
  for (const list of bands.values()) if (list.length < PER_BAND) return false;
  return true;
}

function handleLine(line) {
  if (!line || line.startsWith('PuzzleId')) return;
  stats.rows++;
  const res = pickRow(line.split(','));
  if (res === null) return;
  if (res.reject === 'quality') return void stats.rejectedQuality++;
  if (res.reject === 'illegal') return void stats.rejectedIllegal++;
  const list = bands.get(res.band);
  if (list && list.length < PER_BAND) {
    list.push(res.puzzle);
    stats.kept++;
  }
}

async function* source() {
  if (/^https?:/.test(URL_)) {
    const res = await fetch(URL_);
    if (!res.ok || !res.body) throw new Error(`Download failed: HTTP ${res.status}`);
    for await (const chunk of res.body) yield chunk;
  } else {
    for await (const chunk of createReadStream(URL_)) yield chunk;
  }
}

async function main() {
  console.log(`Reading ${URL_}`);
  const decoder = new TextDecoder();
  let carry = '';
  let done = false;
  let bytes = 0;

  const zstd = new Decompress((chunk) => {
    if (done) return;
    const text = carry + decoder.decode(chunk, { stream: true });
    const lines = text.split('\n');
    carry = lines.pop() ?? '';
    for (const l of lines) {
      handleLine(l.trimEnd());
      if (full()) {
        done = true;
        return;
      }
    }
  });

  for await (const chunk of source()) {
    bytes += chunk.length;
    zstd.push(chunk instanceof Uint8Array ? chunk : new Uint8Array(chunk));
    if (done) break; // stop downloading
    if (stats.rows && stats.rows % 200000 < 2000) {
      process.stdout.write(`\r  ${(bytes / 1e6).toFixed(0)} MB read, ${stats.rows} rows, ${stats.kept} kept   `);
    }
  }
  if (!done && carry) handleLine(carry.trimEnd());

  const puzzles = [...bands.values()].flat().sort((a, b) => a[3] - b[3]);
  mkdirSync(dirname(OUT), { recursive: true });
  writeFileSync(
    OUT,
    JSON.stringify({
      source: 'Lichess puzzle database (CC0), https://database.lichess.org/#puzzles',
      format: ['id', 'fen', 'moves', 'rating', 'themes'],
      puzzles,
    }),
  );
  console.log(
    `\nWrote ${puzzles.length} puzzles to ${OUT}\n` +
      `  rows scanned ${stats.rows}, low quality ${stats.rejectedQuality}, illegal ${stats.rejectedIllegal}, ` +
      `${(bytes / 1e6).toFixed(1)} MB downloaded${done ? ' (stopped early, all bands full)' : ''}`,
  );
  const short = [...bands.entries()].filter(([, l]) => l.length < PER_BAND);
  if (short.length) console.log(`  Bands below target: ${short.map(([b, l]) => `${b}:${l.length}`).join(' ')}`);
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  main().catch((e) => {
    console.error(e);
    process.exit(1);
  });
}
