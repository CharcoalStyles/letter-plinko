# Game dictionary

`assets/data/words.txt` is the word list the game checks words against. It replaces the prototype's
`words.json` from Literary Cannon, which was a 370k-entry list of uncertain licence full of obscure
words ("ajog", "juju", "pmk", "kueh") and proper nouns.

## Source and licence

- **Source:** [SCOWL](http://wordlist.aspell.net/) (Spell Checker Oriented Word Lists) release
  **2020.12.07**, `scowl-2020.12.07.tar.gz` from SourceForge, SHA-256
  `5587667caa20c4891390c2d42dbb4d5c4c3f41bee77af1457ece3ba23fb859cc` (pinned in the build script).
- **Licence:** permissive, MIT/BSD-style. Use, modification, distribution and sale are allowed,
  including commercially, as long as the copyright and permission notices ship with the game and
  its documentation, and modified versions are marked as modified. The underlying sources for the
  levels we use (12Dicts, Brian Kelk's UK list, Moby Words) are public domain, VarCon and the Ispell
  lists carry the same notice-only terms, and WordNet (used for inflections) adds "don't use
  Princeton's name in advertising".
- **Full notice:** `assets/data/words-LICENSE.txt`, which also marks our file as modified. It sits
  in `assets/` so it is bundled with every build.
- **To do before store release:** show `words-LICENSE.txt` on a credits or licences screen in the
  game.

Why SCOWL over ENABLE: ENABLE is public domain but is a Scrabble-style list (173k words) with the
same obscure-word problem as the old list. SCOWL is graded by how common a word is, so we can cut
at a size level instead of hand-pruning.

## What is in it

250,736 words. Built by `tools/dict/build.py`:

1. SCOWL `final/{english,american,british,australian}-words.N` for N <= **80**. This used to be
   55 (a normal spell-checker plus modern words), but players kept hitting real words that only
   appear higher up (dirts is at 80), and obscure or technical words are fine here: if a player
   can spell it from their rack, they've earned it. 80 is about 250k words. Both US and UK/AU
   spellings are accepted (color and colour).
2. Keep only lowercase `a-z`, 3+ letters. That drops proper nouns (SCOWL capitalises them),
   possessives, contractions, abbreviations and accented words.
   Then add back the everyday capitalised words in `tools/dict/allowlist-capitalised.txt`, taken
   from SCOWL's `-upper` lists at the same level and lowercased: days and months, holidays
   (Halloween, Christmas), nationalities, peoples and languages, planets and zodiac signs.
3. Remove offensive and adult words, aimed at an all-ages store rating:
   - SCOWL's own taboo lists (`misc/offensive.1`, `misc/offensive.2`, `misc/profane.1`).
   - `tools/dict/blocklist-extra.txt`: racial, ethnic, religious, homophobic and ableist slurs and
     adult words. Entries can be exact words, prefix stems (`slut*`) or substrings (`*fuck*`), so
     the compound and variant forms at level 80 are caught too.
   - `tools/dict/blocklist-ldnoobw.txt`: the single words from the
     [LDNOOBW](https://github.com/LDNOOBW/List-of-Dirty-Naughty-Obscene-and-Otherwise-Bad-Words)
     English list (CC BY 4.0, attribution in the file), plus their -s plurals.
   - Except `tools/dict/blocklist-exceptions.txt`: everyday words those rules catch by accident
     (wristwatch has "twat" in it, pussycat, retardant, escort, scat, suck).
   About 800 words are removed. A few words with an innocent meaning are dropped anyway (chink,
   dyke, shag, niggard) because the game shows the word big with no context. Edit those files
   and rebuild to change the policy.

Counts by level, for reference (lowercase a-z, 3+ letters, before blocklist): 35: 40k, 40: 45k,
50: 64k, 55: 70k, 60: 80k, 70: 116k, **80: 251k**. Rebuild with `--level` to try another size.

## Format and load cost

Front-coded sorted list, ASCII:

```
#letter-plinko-words 1 250736
0aah
2rdvark
8s
...
```

Each line after the header is one digit (letters shared with the previous word, 0 to 9) then the
rest of the word, so `0aah`, `2rdvark`, `8s` decode to aah, aardvark, aardvarks.

- 1.2 MB on disk (a plain list would be 2.6 MB), about 390 KB gzipped.
- The Haxe `--interp` test decodes it in about 450 ms; compiled targets are faster. Load it once
  at boot. The decoder walks the text line by line, because `split` on the whole file overflows
  the stack on Haxe's eval.

Code:
- Game: `source/words/WordList.hx`. `WordList.load()` reads the asset through OpenFL,
  `has(word)` is a case-insensitive lookup, `words` is the sorted array for bots and hints.
- Bots: `tools/plinko/dict.js`.
- Tests: `haxe tests/test.hxml` (plain Haxe, no Flixel needed).

Rebuild: `python3 tools/dict/build.py` (downloads SCOWL and checks the hash), or pass
`--scowl path/to/scowl-2020.12.07.tar.gz` to use a local copy.

## Bot baseline

`tools/plinko/` holds a byte-identical copy of the JS prototype engine from Literary Cannon PR 4
(`engine.js`, the reference the Haxe port is checked against) and its bots (`sim.js`), now wired to
the new list. Run `node tools/plinko/sim.js 100 B` (B = drop-rack, A = ricochet, AB = both), and add
a JSON options argument to override settings, e.g. `node tools/plinko/sim.js 100 B '{"target":45}'`.
Set `DICT=/path/to/words.json` to compare against another list. Bots never use nudges.

Seeded battles 1 to N, default settings unless noted:

| Mode | Dictionary | Games | Random bot | Greedy bot (full ghost path) | Greedy avg word length | Greedy passes |
|---|---|---|---|---|---|---|
| B Drop-rack, target 60 | old Literary Cannon list | 100 | 0% | 47% | 4.0 | 4 |
| B Drop-rack, target 60 | **new SCOWL list** | 100 | 0% | **4%** | 3.8 | 35 |
| A Ricochet, target 200 | old Literary Cannon list | 20 | 0% | 100% | 6.5 | – |
| A Ricochet, target 200 | **new SCOWL list** | 100 | 0% | **44%** | 5.7 | – |

Drop-rack target sweep with the new list (100 games each):

| Target | 35 | 40 | 45 | 50 | 60 |
|---|---|---|---|---|---|
| Greedy win rate | 94% | 77% | 61% | 29% | 4% |

The random bot wins 0 to 1% at every target.

What it means:
- Dropping the obscure words costs the greedy drop-rack bot about 13 points per battle (avg 59 → 46),
  so the old target of 60 is now almost unwinnable. A target of about **45 to 48** puts the greedy
  bot back near the prototype's ~45 to 60% win rate. The engine's default is left at 60 here; the
  Haxe port can take the new default.
- Passes (pages with no valid word) jump from 4 to 35 per 100 games. That backs up the seed brief's
  note that slot count, rack size or bag mix need tuning, and the problem is now bigger.
- Ricochet stops being trivially easy (100% → 44%) because the bot can no longer find long obscure
  subsequences in the tape.
