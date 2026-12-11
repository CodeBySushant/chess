# Puzzle set builder

Builds `apps/mobile/assets/puzzles/puzzles.json` from the [Lichess puzzle database](https://database.lichess.org/#puzzles) (CC0).

```bash
cd tools/puzzles
npm ci
npm run build                 # ~120 puzzles per 100-point band, 400–2699 → ~2,760 puzzles
PER_BAND=200 npm run build    # bigger set
```

It streams the compressed file and stops as soon as every rating band is full, so it usually
downloads only a small part of it. Filters: rating deviation ≤ 80, popularity ≥ 85, ≥ 500 plays,
2–10 moves. Every puzzle is replayed with chess.js and dropped if any move is illegal.

`seed.csv` holds the 16 puzzles shipped before the first build (used by tests too).
