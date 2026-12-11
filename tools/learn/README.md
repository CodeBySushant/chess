# Learn content

`content.mjs` holds the lessons, opening lines and endgame drills shown in the Learn tab.
`build_learn.mjs` checks every position and move with chess.js (legal moves, and that
forks/checks/mates really happen) and writes `apps/mobile/assets/learn/learn.json`.

```
cd tools/learn
npm install
node build_learn.mjs
```

The build fails with a list of problems if anything is wrong, so bad content never ships.
