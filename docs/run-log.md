# Run logs

Every run records what happened in it, so playtests give real data to tune against. To get it out:

- **During a run:** pause, then **Export Run Log**. COPY puts the JSON on the clipboard (in a browser, SAVE FILE downloads it as a `.json` file too). Paste it into the project chat or a file.
- **After a run:** the main menu has **Last Run Log** for the last run that ended (lost, won, or replaced by New Run).

The log is saved with the run after every shot, round and pick, so it survives closing the game. A board you quit part-way through stays in the log, marked `abandoned`, and the board started again on Continue follows it.

## Versions

Each log is stamped with `version` (the app version in `Project.xml`) and `commit` (the git commit the build came from, with `+changes` if it had uncommitted edits). Bump the version in `Project.xml` when the rules change, so logs from before and after can be told apart. The exact rules for a log are in the repo at its commit. The version and commit are also shown at the bottom right of the main menu.

## Format (`format: 1`)

```jsonc
{
  "format": 1, "version": "0.3.0", "commit": "abc1234", "built": "2026-12-19 11:45",
  "platform": "html5" | "html5-mobile" | "android" | ...,
  "started": "2026-12-19 11:45:57", "exported": "...",
  "resumed": 0,              // times the run was continued from a save
  "cheats": ["T"],           // debug cheat keys used, so cheated runs can be left out
  "end": "lost" | "won",     // once the run is over
  "boards": [{
    "act": 1, "board": 4, "target": 405,
    "boss": "TallOrder", "bossLetter": "n",          // boss boards only
    "lives": 3, "coins": 10, "pegs": 24, "shots": 3, // going in
    "levels": {"peg-letter": 1}, "relics": ["ExtraHeart"],
    "rounds": [{
      "round": 1,
      "pegs": ["e", "a:2L", "bumper", ...],          // every peg dealt
      "shots": [{"aim": 0.081, "hits": ["t", "e:gold"], "bumps": 1}],
      "words": [{"word": "tee", "tiles": ["", "gold", ""], "score": 12, "points": 3,
                 "lengthMult": 1, "parts": [{"name": "opener", "mult": 2}], "goldCoins": 2}],
      "leftover": "xq", "leftoverBonus": 9, "total": 21, "coins": 0, "boardScore": 21
    }],
    "result": { /* Run.BoardResult: score, cleared, coins, lostLife, ended, won */ },
    "pick": {"relic": false, "offers": ["vowels", "peg-letter"],
             "actions": [{"action": "take", "id": "vowels", "cost": 0, "coins": 10}]},
    "abandoned": true          // quit part-way through
  }]
}
```

- A tile or peg is its letter, with `:tag` for a special: `2L` letter x2, `1.5W` word x1.5, `gold`, `ball` (extra ball), `bomb`, `split`. A bumper is just `bumper`.
- `aim` is the cannon angle in radians: 0 is straight down, positive is to the right.
- Pick actions: `take`, `levelUp`, `reroll`, `extraCard`, `buyLife`, `freeze`, `unfreeze`, `next`, `skip`, `endRun`. `coins` is what was left afterwards; `offers` is listed when the cards on offer changed.

Code: `source/utils/RunLog.hx` (the record), `source/utils/Version.hx`, `source/states/subStates/RunLogSubState.hx` (the export screen).
